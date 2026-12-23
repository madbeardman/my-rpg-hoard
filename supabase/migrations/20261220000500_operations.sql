-- Generate fixed, schema-qualified PL/pgSQL at migration time only. The five
-- entry points below have no EXECUTE, table identifiers or SQL supplied at runtime.
grant create on schema public to hoard_writer;

do $migration$
declare
  op record;
  relation text;
  cols text;
  allowed text;
  assignments text;
  blanks text;
  body text;
begin
  for op in select * from (values
    ('record_acquisitions',array['purchases','purchase_items','refunds','entitlements','holdings'],false),
    ('configure_goals',array['goals','goal_titles','goal_variants'],false),
    ('save_preferences',array['preferences'],false),
    ('save_discoveries',array['discoveries'],false),
    ('edit_catalogue',array['publishers','game_systems','game_editions','product_ranges','product_types',
      'products','product_publishers','product_editions','range_memberships','variant_categories',
      'variants','formats','releases','variant_intentions','release_identifiers','release_images','product_links'],true)
  ) as operations(fn,sections,editor)
  loop
    body := format($template$
declare
  actor uuid := %s;
  entry jsonb;
  patch jsonb;
  row_id uuid;
  expected bigint;
  action text;
  changed bigint;
  result jsonb := '[]';
  known_subtotals uuid[];
  claimed uuid[] := '{}';
begin
  if %s or current_setting('transaction_isolation') <> 'read committed' then
    raise exception 'Invalid session' using errcode='42501';
  end if;
  if jsonb_typeof(batch) is distinct from 'object' or batch = '{}' or batch - %L::text[] <> '{}' then
    raise exception 'Invalid operation sections';
  end if;
  -- Every writer locks before reading. A catalogue edit excludes changes to
  -- dependent personal rows. Different collectors can write concurrently.
  if actor is null then
    perform pg_advisory_xact_lock(27120, 0);
  else
    perform pg_advisory_xact_lock_shared(27120, 0);
    perform pg_advisory_xact_lock(27121, hashtext(actor::text));
  end if;
  -- Do not let an existing refund lose its known limit through a line edit.
  if %s then
    select array_agg(p.id) into known_subtotals
    from public.purchases p where p.user_id=actor and p.total is null
      and p.deleted_at is null and exists (
        select from public.purchase_items i where i.user_id=actor and i.purchase_id=p.id
          and i.deleted_at is null having count(*)>0 and count(*)=count(i.price))
      and exists (select from public.refunds r where r.user_id=actor
                  and r.purchase_id=p.id and r.deleted_at is null);
  end if;
$template$,
      case when op.editor then 'null' else 'hoard_private.caller()' end,
      case when op.editor then 'current_setting(''role'') <> ''hoard_editor'''
           else 'actor is null' end,op.sections,case when op.fn='record_acquisitions' then 'true' else 'false' end);
    foreach relation in array op.sections loop
      -- Snapshot editable fields in this migration. Never include generated or protected fields.
      select string_agg(quote_ident(attname),', ' order by attnum),
             array_agg(attname order by attnum)::text,
             string_agg(format('%I = x.%I',attname,attname),', ' order by attnum),
             string_agg(format('if patch ? %L and (patch->>%L) ~ ''^[[:space:]]*$'' then patch := patch || jsonb_build_object(%L,null); end if;',
                               attname,attname,attname), E'\n    ')
               filter (where atttypid='text'::regtype and not attnotnull and attname <> 'language_tag')
        into cols,allowed,assignments,blanks
        from pg_attribute where attrelid=format('public.%I',relation)::regclass
          and attnum>0 and not attisdropped
          and attname not in ('id','user_id','created_at','updated_at','deleted_at','version','lookup_value');

      body := body || format($section$
  for entry in select value from jsonb_array_elements(batch->%1$L) loop
    if jsonb_typeof(entry) <> 'object' or entry - array['id','expected_version','action','values'] <> '{}' then
      raise exception 'Invalid envelope';
    end if;
    row_id := (entry->>'id')::uuid;
    expected := (entry->>'expected_version')::bigint;
    action := coalesce(entry->>'action','create');
    patch := coalesce(entry->'values','{}');
    if row_id is null or jsonb_typeof(patch) <> 'object' or patch - %2$L::text[] <> '{}' then
      raise exception 'Invalid fields';
    end if;
    %3$s
    if action = 'create' and expected is null then
      insert into public.%1$I (id, %4$s %5$s)
        select row_id, %6$s %5$s from jsonb_populate_record(null::public.%1$I,patch) x
        returning version into changed;
    elsif expected > 0 and action = 'update' and patch <> '{}' then
      if %1$L = 'entitlements' and patch->>'state'='fulfilled' and exists (
        select from public.entitlements e where e.id=row_id and e.user_id=actor and e.state <> 'fulfilled'
      ) then
        claimed := array_append(claimed,row_id);
      end if;
      update public.%1$I t set %7$s
        from public.%1$I old_row
        cross join lateral jsonb_populate_record(old_row,patch) x
        where t.id=row_id and old_row.id=t.id %8$s and t.version=expected and t.deleted_at is null
        returning t.version into changed;
    elsif expected > 0 and action in ('delete','restore') and patch = '{}' then
      update public.%1$I t set deleted_at=case when action='delete' then clock_timestamp() end
        where t.id=row_id %8$s and t.version=expected and (t.deleted_at is null)=(action='delete')
        returning t.version into changed;
    else
      raise exception 'Invalid action';
    end if;
    if changed is null then raise exception 'Unavailable row or stale version'; end if;
    result := result || jsonb_build_object('section',%1$L,'id',row_id,'version',changed);
  end loop;
$section$,relation,allowed,coalesce(blanks,''),
        case when op.editor then '' else 'user_id,' end,cols,
        case when op.editor then '' else 'actor,' end,assignments,
        case when op.editor then '' else 'and t.user_id=actor' end);
    end loop;
    body := body || $tail$
  if result = '[]' then raise exception 'Empty batch'; end if;
  if exists (select from public.holdings h where h.user_id=actor and h.entitlement_id=any(claimed)
             and (h.state <> 'owned' or h.deleted_at is not null)) then
    raise exception 'Claim must deliver a current copy';
  end if;
  if exists (
    select from public.refunds r join public.purchases p on p.id=r.purchase_id
    where r.user_id=actor and r.deleted_at is null and p.id=any(known_subtotals) and p.total is null
      and not exists (select from public.purchase_items i where i.user_id=actor and i.purchase_id=p.id
                      and i.deleted_at is null having count(*)>0 and count(*)=count(i.price))
  ) then raise exception 'Preserve known expenditure'; end if;
  perform hoard_private.validate_graph(actor);
  return result;
exception
  when insufficient_privilege then raise exception 'Not authorised' using errcode='42501';
  when integrity_constraint_violation or data_exception or raise_exception then
    raise exception 'Invalid change, inaccessible record or stale version' using errcode='P0001';
end
$tail$;
    execute format('create function public.%I(batch jsonb) returns jsonb language plpgsql security definer set search_path = %L as %L',op.fn,'',body);
    execute format('alter function public.%I(jsonb) owner to hoard_writer',op.fn);
    execute format('revoke all on function public.%I(jsonb) from public, anon, authenticated, service_role',op.fn);
    execute format('grant execute on function public.%I(jsonb) to %I',op.fn,
                   case when op.editor then 'hoard_editor' else 'authenticated' end);
  end loop;
end
$migration$;
revoke create on schema public from hoard_writer;
