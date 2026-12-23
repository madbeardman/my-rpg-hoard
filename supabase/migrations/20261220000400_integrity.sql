-- Invoker functions. Only the non-login writer and trusted maintenance have schema access.
create function hoard_private.catalogue_guard() returns trigger
language plpgsql set search_path = '' as $$
begin
  if tg_table_name = 'releases' then
    if tg_op = 'UPDATE' then
      if (new.variant_id,new.format_id,new.issue_key) is distinct from
         (old.variant_id,old.format_id,old.issue_key) then
        raise exception 'Immutable release identity';
      end if;
      if old.published_on is not null and new.published_on is null then
        raise exception 'Preserve publication date';
      end if;
      if old.availability in ('current','out_of_print','discontinued')
         and new.availability not in ('current','out_of_print','discontinued') then
        raise exception 'Preserve publication evidence';
      end if;
    end if;
    new.language_tag := lower(btrim(new.language_tag));
    if new.published_on > current_date then
      raise exception 'Use published_on only for actual publication';
    end if;
  elsif tg_table_name = 'release_identifiers' then
    new.kind := lower(btrim(new.kind));
    new.issuer := nullif(lower(btrim(new.issuer)), '');
    new.lookup_value := case new.kind
      when 'isbn' then upper(regexp_replace(new.raw_value,'[-[:space:]]','','g'))
      when 'barcode' then regexp_replace(new.raw_value,'[[:space:]]','','g')
      else btrim(new.raw_value) end;
    if new.kind = 'barcode' and new.lookup_value !~ '^[0-9]+$' then
      raise exception 'Barcode must contain digits';
    end if;
    if new.kind = 'isbn' and new.lookup_value !~ '^([0-9]{9}[0-9X]|[0-9]{13})$' then
      raise exception 'Invalid ISBN shape';
    end if;
  elsif tg_table_name = 'variants' then
    if new.product_id <> old.product_id then raise exception 'Immutable variant title'; end if;
  elsif tg_table_name = 'formats' then
    if new.medium <> old.medium then raise exception 'Immutable medium'; end if;
  end if;
  return new;
end $$;

create trigger guard before insert or update on public.releases
  for each row execute function hoard_private.catalogue_guard();
create trigger guard before insert or update on public.release_identifiers
  for each row execute function hoard_private.catalogue_guard();
create trigger guard before update on public.variants
  for each row execute function hoard_private.catalogue_guard();
create trigger guard before update on public.formats
  for each row execute function hoard_private.catalogue_guard();

create function hoard_private.history_guard() returns trigger
language plpgsql set search_path = '' as $$
begin
  if tg_table_name = 'holdings' then
    if (new.release_id,new.item_id,new.entitlement_id) is distinct from
       (old.release_id,old.item_id,old.entitlement_id) then
      raise exception 'Immutable acquisition links';
    end if;
    if old.state in ('owned','returned','sold','gifted','lost','disposed')
       and old.received_on is distinct from new.received_on then
      raise exception 'Preserve original receipt';
    end if;
    if new.state <> old.state and not (
      (old.state = 'pledged' and new.state in ('ordered','awaiting_release','owned','cancelled')) or
      (old.state = 'ordered' and new.state in ('awaiting_release','owned','cancelled')) or
      (old.state = 'awaiting_release' and new.state in ('owned','cancelled')) or
      (old.state = 'owned' and new.state in ('returned','sold','gifted','lost','disposed'))
    ) then raise exception 'Invalid holding transition'; end if;
  elsif tg_table_name = 'entitlements' then
    if (new.release_id,new.item_id) is distinct from (old.release_id,old.item_id)
       or (new.state <> old.state and not (
         (old.state = 'awaiting_release' and new.state in ('awaiting_claim','fulfilled','revoked')) or
         (old.state = 'awaiting_claim' and new.state in ('fulfilled','revoked'))
       )) then raise exception 'Invalid entitlement change'; end if;
  elsif tg_table_name = 'purchases' then
    if (old.total is not null and new.total is distinct from old.total)
       or (old.currency is not null and new.currency is distinct from old.currency) then
      raise exception 'Preserve recorded total and currency';
    end if;
  elsif tg_table_name = 'purchase_items' then
    if new.purchase_id <> old.purchase_id or
       (old.release_id is not null and new.release_id is distinct from old.release_id) or
       (old.product_id is not null and new.product_id is distinct from old.product_id
        and not exists (select 1 from public.releases r join public.variants v on v.id = r.variant_id
                        where r.id = new.release_id and v.product_id = old.product_id)) then
      raise exception 'Invalid purchase item resolution';
    end if;
  elsif tg_table_name = 'refunds' then
    if new.purchase_id <> old.purchase_id then raise exception 'Immutable refund purchase'; end if;
  end if;
  return new;
end $$;

create trigger guard before update on public.holdings
  for each row execute function hoard_private.history_guard();
create trigger guard before update on public.entitlements
  for each row execute function hoard_private.history_guard();
create trigger guard before update on public.purchases
  for each row execute function hoard_private.history_guard();
create trigger guard before update on public.purchase_items
  for each row execute function hoard_private.history_guard();
create trigger guard before update on public.refunds
  for each row execute function hoard_private.history_guard();

-- Final-state checks run once after an authorised batch, before returning to the caller.
-- A null owner denotes an editorial operation which can affect any collector.
create function hoard_private.validate_graph(owner_id uuid) returns void
language plpgsql set search_path = '' as $$
begin
  if owner_id is null and exists (
    select 1 from public.variant_intentions i join public.releases r using (variant_id)
    where i.deleted_at is null and i.state = 'confirmed_absent'
      and (r.published_on is not null or r.availability in ('current','out_of_print','discontinued'))
  ) then raise exception 'Published issue contradicts absence'; end if;

  -- Live children require live parents, including on restore.
  if exists (
    select 1 from public.game_editions c join public.game_systems p on p.id=c.system_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.product_ranges c join public.publishers p on p.id=c.publisher_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.products c join public.product_types p on p.id=c.type_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.product_publishers c join public.products p on p.id=c.product_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.product_publishers c join public.publishers p on p.id=c.publisher_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.product_editions c join public.products p on p.id=c.product_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.product_editions c join public.game_editions p on p.id=c.edition_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.range_memberships c join public.products p on p.id=c.product_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.range_memberships c join public.product_ranges p on p.id=c.range_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.variants c join public.products p on p.id=c.product_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.variants c join public.variant_categories p on p.id=c.category_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.releases c join public.variants p on p.id=c.variant_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.releases c join public.formats p on p.id=c.format_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.variant_intentions c join public.variants p on p.id=c.variant_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.release_identifiers c join public.releases p on p.id=c.release_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.release_images c join public.releases p on p.id=c.release_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.product_links c join public.products p on p.id=c.from_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.product_links c join public.products p on p.id=c.to_id
      where owner_id is null and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.refunds c join public.purchases p on p.id=c.purchase_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.purchase_items c join public.purchases p on p.id=c.purchase_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.purchase_items c join public.products p on p.id=c.product_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.purchase_items c join public.releases p on p.id=c.release_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.holdings c join public.releases p on p.id=c.release_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.holdings c join public.purchase_items p on p.id=c.item_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.holdings c join public.entitlements p on p.id=c.entitlement_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.entitlements c join public.releases p on p.id=c.release_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.entitlements c join public.purchase_items p on p.id=c.item_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.preferences c join public.products p on p.id=c.product_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.preferences c join public.releases p on p.id=c.release_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.goals c join public.game_editions p on p.id=c.edition_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.goals c join public.product_ranges p on p.id=c.range_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.goal_titles c join public.goals p on p.id=c.goal_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.goal_titles c join public.products p on p.id=c.product_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.goal_variants c join public.goals p on p.id=c.goal_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.goal_variants c join public.variant_categories p on p.id=c.category_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.goal_variants c join public.variants p on p.id=c.variant_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
    union all
    select 1 from public.discoveries c join public.products p on p.id=c.product_id
      where (owner_id is null or c.user_id = owner_id) and c.deleted_at is null and p.deleted_at is not null
  ) then raise exception 'Inactive parent'; end if;

  -- Pre-aggregate each source independently. Null gross means the evidence is incomplete.
  if exists (
    select 1 from public.purchases p
    cross join lateral (
      select count(i.price) as priced,
        case when count(*) = count(i.price) then sum(i.price) end as subtotal
      from public.purchase_items i where i.user_id = p.user_id and i.purchase_id = p.id
        and i.deleted_at is null
    ) lines
    cross join lateral (
      select sum(r.amount) as repaid from public.refunds r
      where r.user_id = p.user_id and r.purchase_id = p.id and r.deleted_at is null
    ) refunds
    where p.deleted_at is null and (owner_id is null or p.user_id = owner_id)
      and ((p.currency is null and (lines.priced > 0 or refunds.repaid is not null))
           or refunds.repaid > coalesce(p.total,lines.subtotal))
  ) then raise exception 'Currency or repayment limit'; end if;

  if exists (
    select 1 from public.entitlements e
    join public.releases r on r.id = e.release_id
    join public.formats f on f.id = r.format_id
    left join public.holdings h on h.user_id = e.user_id and h.entitlement_id = e.id
    where (owner_id is null or e.user_id = owner_id)
      and (f.medium <> 'digital' or (e.state = 'fulfilled') <> (h.id is not null)
        or (h.id is not null and (h.release_id <> e.release_id
          or (e.deleted_at is null) <> (h.deleted_at is null)
          or h.state in ('cancelled','pledged','ordered','awaiting_release'))))
  ) then raise exception 'Inconsistent digital fulfilment'; end if;

  if exists (
    with sources as (
      select user_id,item_id,release_id from public.holdings where item_id is not null
      union all
      select user_id,item_id,release_id from public.entitlements where item_id is not null
    )
    select 1 from sources s join public.purchase_items i on (s.user_id,s.item_id) = (i.user_id,i.id)
    join public.releases r on r.id = s.release_id join public.variants v on v.id = r.variant_id
    where owner_id is null or s.user_id = owner_id
    group by s.user_id,s.item_id
    having count(*) > 1 or bool_or(i.release_id <> s.release_id or i.product_id <> v.product_id)
  ) then raise exception 'Invalid or duplicate acquisition source'; end if;

  if exists (
    select 1 from public.goals g where g.deleted_at is null
      and (owner_id is null or owner_id = g.user_id) and (
        (g.scope = 'selected_titles') <> exists (
          select 1 from public.goal_titles t where t.user_id=g.user_id and t.goal_id=g.id and t.deleted_at is null)
        or (g.strategy <> 'any') <> exists (
          select 1 from public.goal_variants c where c.user_id=g.user_id and c.goal_id=g.id
            and c.deleted_at is null and c.role='preferred')
        or exists (
          select 1 from public.goal_variants c where c.user_id=g.user_id and c.goal_id=g.id
            and c.deleted_at is null and c.role='alternative' and g.strategy <> 'preferred')
      )
  ) then raise exception 'Incomplete goal configuration'; end if;

  if exists (
    with selections as (
      select user_id,goal_id,product_id,false as exact from public.goal_titles where deleted_at is null
      union all
      select c.user_id,c.goal_id,v.product_id,true from public.goal_variants c
        join public.variants v on v.id=c.variant_id where c.deleted_at is null
    )
    select 1 from selections s join public.goals g on (s.user_id,s.goal_id)=(g.user_id,g.id)
    where (owner_id is null or owner_id=g.user_id) and (
      (g.edition_id is not null and not exists (select 1 from public.product_editions m
        where m.product_id=s.product_id and m.edition_id=g.edition_id and m.deleted_at is null))
      or (g.range_id is not null and not exists (select 1 from public.range_memberships m
        where m.product_id=s.product_id and m.range_id=g.range_id and m.deleted_at is null))
      or (s.exact and g.scope='selected_titles' and not exists (select 1 from public.goal_titles t
        where t.user_id=g.user_id and t.goal_id=g.id and t.product_id=s.product_id and t.deleted_at is null))
    )
  ) then raise exception 'Goal target outside scope'; end if;
end $$;

revoke all on all functions in schema hoard_private from public, anon, authenticated, service_role;
grant execute on function hoard_private.validate_graph(uuid) to hoard_writer;
