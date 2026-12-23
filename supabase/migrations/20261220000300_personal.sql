create table public.purchases (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  user_id uuid not null references auth.users(id) on delete restrict,
  retailer text check (retailer ~ '[^[:space:]]'),
  purchased_on date,
  currency text check (currency ~ '[^[:space:]]'),
  total numeric(16,4) check (total >= 0 and total < 'Infinity'::numeric),
  method text check (method ~ '[^[:space:]]'),
  notes text check (notes ~ '[^[:space:]]'),
  unique (user_id, id),
  check (currency ~ '^[A-Z]{3}$'),
  check (total is null or currency is not null)
);
alter table public.purchases enable row level security;
revoke all on public.purchases from public, anon, authenticated, service_role;
grant select on public.purchases to authenticated;
create policy live_read on public.purchases for select to authenticated using (deleted_at is null and user_id = (select auth.uid()));
grant select, insert, update on public.purchases to hoard_writer;
create policy internal_read on public.purchases for select to hoard_writer
  using (user_id = (select hoard_private.caller()) or current_setting('role') = 'hoard_editor');
create policy internal_insert on public.purchases for insert to hoard_writer
  with check (user_id = (select hoard_private.caller()));
create policy internal_update on public.purchases for update to hoard_writer
  using (user_id = (select hoard_private.caller())) with check (user_id = (select hoard_private.caller()));
create trigger stamp before insert or update on public.purchases
  for each row execute function hoard_private.stamp();

create table public.refunds (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  user_id uuid not null references auth.users(id) on delete restrict,
  purchase_id uuid not null,
  refunded_on date not null,
  amount numeric(16,4) not null check (amount > 0 and amount < 'Infinity'::numeric),
  notes text check (notes ~ '[^[:space:]]'),
  foreign key (user_id, purchase_id) references public.purchases(user_id, id) on delete restrict
);
alter table public.refunds enable row level security;
revoke all on public.refunds from public, anon, authenticated, service_role;
grant select on public.refunds to authenticated;
create policy live_read on public.refunds for select to authenticated using (deleted_at is null and user_id = (select auth.uid()));
grant select, insert, update on public.refunds to hoard_writer;
create policy internal_read on public.refunds for select to hoard_writer
  using (user_id = (select hoard_private.caller()) or current_setting('role') = 'hoard_editor');
create policy internal_insert on public.refunds for insert to hoard_writer
  with check (user_id = (select hoard_private.caller()));
create policy internal_update on public.refunds for update to hoard_writer
  using (user_id = (select hoard_private.caller())) with check (user_id = (select hoard_private.caller()));
create trigger stamp before insert or update on public.refunds
  for each row execute function hoard_private.stamp();

create table public.purchase_items (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  user_id uuid not null references auth.users(id) on delete restrict,
  purchase_id uuid not null,
  product_id uuid,
  release_id uuid,
  price numeric(16,4) check (price >= 0 and price < 'Infinity'::numeric),
  method text check (method ~ '[^[:space:]]'),
  notes text check (notes ~ '[^[:space:]]'),
  unique (user_id, id),
  foreign key (user_id, purchase_id) references public.purchases(user_id, id) on delete restrict,
  foreign key (product_id) references public.products(id) on delete restrict,
  foreign key (release_id) references public.releases(id) on delete restrict,
  check (num_nonnulls(product_id, release_id) = 1)
);
alter table public.purchase_items enable row level security;
revoke all on public.purchase_items from public, anon, authenticated, service_role;
grant select on public.purchase_items to authenticated;
create policy live_read on public.purchase_items for select to authenticated using (deleted_at is null and user_id = (select auth.uid()));
grant select, insert, update on public.purchase_items to hoard_writer;
create policy internal_read on public.purchase_items for select to hoard_writer
  using (user_id = (select hoard_private.caller()) or current_setting('role') = 'hoard_editor');
create policy internal_insert on public.purchase_items for insert to hoard_writer
  with check (user_id = (select hoard_private.caller()));
create policy internal_update on public.purchase_items for update to hoard_writer
  using (user_id = (select hoard_private.caller())) with check (user_id = (select hoard_private.caller()));
create trigger stamp before insert or update on public.purchase_items
  for each row execute function hoard_private.stamp();
create index on public.purchase_items (user_id, purchase_id);
create index on public.purchase_items (product_id);
create index on public.purchase_items (release_id);

create table public.entitlements (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  user_id uuid not null references auth.users(id) on delete restrict,
  release_id uuid not null,
  item_id uuid,
  state text not null check (state ~ '[^[:space:]]'),
  library text check (library ~ '[^[:space:]]'),
  notes text check (notes ~ '[^[:space:]]'),
  unique (user_id, id),
  unique (user_id, item_id),
  foreign key (release_id) references public.releases(id) on delete restrict,
  foreign key (user_id, item_id) references public.purchase_items(user_id, id) on delete restrict,
  check (state in ('awaiting_release', 'awaiting_claim', 'fulfilled', 'revoked'))
);
alter table public.entitlements enable row level security;
revoke all on public.entitlements from public, anon, authenticated, service_role;
grant select on public.entitlements to authenticated;
create policy live_read on public.entitlements for select to authenticated using (deleted_at is null and user_id = (select auth.uid()));
grant select, insert, update on public.entitlements to hoard_writer;
create policy internal_read on public.entitlements for select to hoard_writer
  using (user_id = (select hoard_private.caller()) or current_setting('role') = 'hoard_editor');
create policy internal_insert on public.entitlements for insert to hoard_writer
  with check (user_id = (select hoard_private.caller()));
create policy internal_update on public.entitlements for update to hoard_writer
  using (user_id = (select hoard_private.caller())) with check (user_id = (select hoard_private.caller()));
create trigger stamp before insert or update on public.entitlements
  for each row execute function hoard_private.stamp();
create index on public.entitlements (release_id);

create table public.holdings (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  user_id uuid not null references auth.users(id) on delete restrict,
  release_id uuid not null,
  item_id uuid,
  entitlement_id uuid,
  state text not null check (state ~ '[^[:space:]]'),
  received_on date,
  state_changed_on date,
  state_reason text check (state_reason ~ '[^[:space:]]'),
  location text check (location ~ '[^[:space:]]'),
  notes text check (notes ~ '[^[:space:]]'),
  unique (user_id, item_id),
  unique (user_id, entitlement_id),
  foreign key (release_id) references public.releases(id) on delete restrict,
  foreign key (user_id, item_id) references public.purchase_items(user_id, id) on delete restrict,
  foreign key (user_id, entitlement_id) references public.entitlements(user_id, id) on delete restrict,
  check (state in ('pledged', 'ordered', 'awaiting_release', 'owned', 'cancelled', 'returned', 'sold', 'gifted', 'lost', 'disposed')),
  check (num_nonnulls(item_id, entitlement_id) <= 1),
  check (received_on is null or state not in ('pledged','ordered','awaiting_release','cancelled')),
  check (state_changed_on >= received_on)
);
alter table public.holdings enable row level security;
revoke all on public.holdings from public, anon, authenticated, service_role;
grant select on public.holdings to authenticated;
create policy live_read on public.holdings for select to authenticated using (deleted_at is null and user_id = (select auth.uid()));
grant select, insert, update on public.holdings to hoard_writer;
create policy internal_read on public.holdings for select to hoard_writer
  using (user_id = (select hoard_private.caller()) or current_setting('role') = 'hoard_editor');
create policy internal_insert on public.holdings for insert to hoard_writer
  with check (user_id = (select hoard_private.caller()));
create policy internal_update on public.holdings for update to hoard_writer
  using (user_id = (select hoard_private.caller())) with check (user_id = (select hoard_private.caller()));
create trigger stamp before insert or update on public.holdings
  for each row execute function hoard_private.stamp();
create index on public.holdings (release_id);

create table public.preferences (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  user_id uuid not null references auth.users(id) on delete restrict,
  product_id uuid,
  release_id uuid,
  medium text check (medium ~ '[^[:space:]]'),
  intent text not null check (intent ~ '[^[:space:]]'),
  notes text check (notes ~ '[^[:space:]]'),
  foreign key (product_id) references public.products(id) on delete restrict,
  foreign key (release_id) references public.releases(id) on delete restrict,
  check (num_nonnulls(product_id, release_id) = 1),
  check (medium is null or release_id is null),
  check (medium in ('physical', 'digital')),
  check (intent in ('needed', 'wanted', 'interested', 'not_interested', 'unclassified'))
);
alter table public.preferences enable row level security;
revoke all on public.preferences from public, anon, authenticated, service_role;
grant select on public.preferences to authenticated;
create policy live_read on public.preferences for select to authenticated using (deleted_at is null and user_id = (select auth.uid()));
grant select, insert, update on public.preferences to hoard_writer;
create policy internal_read on public.preferences for select to hoard_writer
  using (user_id = (select hoard_private.caller()) or current_setting('role') = 'hoard_editor');
create policy internal_insert on public.preferences for insert to hoard_writer
  with check (user_id = (select hoard_private.caller()));
create policy internal_update on public.preferences for update to hoard_writer
  using (user_id = (select hoard_private.caller())) with check (user_id = (select hoard_private.caller()));
create trigger stamp before insert or update on public.preferences
  for each row execute function hoard_private.stamp();
create unique index on public.preferences (user_id, product_id, release_id, medium) nulls not distinct where deleted_at is null;
create index on public.preferences (user_id);
create index on public.preferences (product_id);
create index on public.preferences (release_id);

create table public.goals (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  user_id uuid not null references auth.users(id) on delete restrict,
  edition_id uuid,
  range_id uuid,
  scope text not null check (scope ~ '[^[:space:]]'),
  activity text not null check (activity ~ '[^[:space:]]'),
  medium_rule text not null check (medium_rule ~ '[^[:space:]]'),
  strategy text not null check (strategy ~ '[^[:space:]]'),
  priority integer not null,
  unique (user_id, id),
  foreign key (edition_id) references public.game_editions(id) on delete restrict,
  foreign key (range_id) references public.product_ranges(id) on delete restrict,
  check (num_nonnulls(edition_id, range_id) = 1),
  check (priority >= 0),
  check (scope in ('all_titles', 'all_physical_titles', 'all_digital_titles', 'all_variants', 'selected_titles')),
  check (activity in ('active', 'paused', 'stopped', 'not_interested', 'unclassified')),
  check (medium_rule in ('physical_only', 'digital_only', 'either', 'both', 'physical_with_complimentary')),
  check (strategy in ('any', 'preferred', 'exclusive')),
  check (scope <> 'all_variants' or strategy = 'any'),
  check (scope <> 'all_physical_titles' or medium_rule in ('physical_only','physical_with_complimentary')),
  check (scope <> 'all_digital_titles' or medium_rule = 'digital_only')
);
alter table public.goals enable row level security;
revoke all on public.goals from public, anon, authenticated, service_role;
grant select on public.goals to authenticated;
create policy live_read on public.goals for select to authenticated using (deleted_at is null and user_id = (select auth.uid()));
grant select, insert, update on public.goals to hoard_writer;
create policy internal_read on public.goals for select to hoard_writer
  using (user_id = (select hoard_private.caller()) or current_setting('role') = 'hoard_editor');
create policy internal_insert on public.goals for insert to hoard_writer
  with check (user_id = (select hoard_private.caller()));
create policy internal_update on public.goals for update to hoard_writer
  using (user_id = (select hoard_private.caller())) with check (user_id = (select hoard_private.caller()));
create trigger stamp before insert or update on public.goals
  for each row execute function hoard_private.stamp();
create unique index on public.goals (user_id, priority) nulls not distinct where deleted_at is null;
create index on public.goals (edition_id);
create index on public.goals (range_id);

create table public.goal_titles (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  user_id uuid not null references auth.users(id) on delete restrict,
  goal_id uuid not null,
  product_id uuid not null,
  foreign key (user_id, goal_id) references public.goals(user_id, id) on delete restrict,
  foreign key (product_id) references public.products(id) on delete restrict
);
alter table public.goal_titles enable row level security;
revoke all on public.goal_titles from public, anon, authenticated, service_role;
grant select on public.goal_titles to authenticated;
create policy live_read on public.goal_titles for select to authenticated using (deleted_at is null and user_id = (select auth.uid()));
grant select, insert, update on public.goal_titles to hoard_writer;
create policy internal_read on public.goal_titles for select to hoard_writer
  using (user_id = (select hoard_private.caller()) or current_setting('role') = 'hoard_editor');
create policy internal_insert on public.goal_titles for insert to hoard_writer
  with check (user_id = (select hoard_private.caller()));
create policy internal_update on public.goal_titles for update to hoard_writer
  using (user_id = (select hoard_private.caller())) with check (user_id = (select hoard_private.caller()));
create trigger stamp before insert or update on public.goal_titles
  for each row execute function hoard_private.stamp();
create unique index on public.goal_titles (user_id, goal_id, product_id) nulls not distinct where deleted_at is null;
create index on public.goal_titles (user_id, goal_id);
create index on public.goal_titles (product_id);

create table public.goal_variants (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  user_id uuid not null references auth.users(id) on delete restrict,
  goal_id uuid not null,
  category_id uuid,
  variant_id uuid,
  rank integer not null,
  role text not null check (role ~ '[^[:space:]]'),
  fallback text check (fallback ~ '[^[:space:]]'),
  foreign key (user_id, goal_id) references public.goals(user_id, id) on delete restrict,
  foreign key (category_id) references public.variant_categories(id) on delete restrict,
  foreign key (variant_id) references public.variants(id) on delete restrict,
  check (rank > 0),
  check (num_nonnulls(category_id, variant_id) = 1),
  check ((role = 'preferred' and fallback is null) or
         (role = 'alternative' and fallback is not null and fallback in ('always','confirmed_absent','confirmed_absent_or_cancelled')))
);
alter table public.goal_variants enable row level security;
revoke all on public.goal_variants from public, anon, authenticated, service_role;
grant select on public.goal_variants to authenticated;
create policy live_read on public.goal_variants for select to authenticated using (deleted_at is null and user_id = (select auth.uid()));
grant select, insert, update on public.goal_variants to hoard_writer;
create policy internal_read on public.goal_variants for select to hoard_writer
  using (user_id = (select hoard_private.caller()) or current_setting('role') = 'hoard_editor');
create policy internal_insert on public.goal_variants for insert to hoard_writer
  with check (user_id = (select hoard_private.caller()));
create policy internal_update on public.goal_variants for update to hoard_writer
  using (user_id = (select hoard_private.caller())) with check (user_id = (select hoard_private.caller()));
create trigger stamp before insert or update on public.goal_variants
  for each row execute function hoard_private.stamp();
create unique index on public.goal_variants (user_id, goal_id, rank) nulls not distinct where deleted_at is null;
create unique index on public.goal_variants (user_id, goal_id, category_id, variant_id) nulls not distinct where deleted_at is null;
create index on public.goal_variants (user_id, goal_id);
create index on public.goal_variants (category_id);
create index on public.goal_variants (variant_id);

create table public.discoveries (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  user_id uuid not null references auth.users(id) on delete restrict,
  photo_path text check (photo_path ~ '[^[:space:]]'),
  provisional_title text check (provisional_title ~ '[^[:space:]]'),
  notes text check (notes ~ '[^[:space:]]'),
  observed_price numeric(16,4) check (observed_price >= 0 and observed_price < 'Infinity'::numeric),
  currency text check (currency ~ '[^[:space:]]'),
  retailer_or_event text check (retailer_or_event ~ '[^[:space:]]'),
  discovered_on date,
  barcode text check (barcode ~ '[^[:space:]]'),
  product_id uuid,
  foreign key (product_id) references public.products(id) on delete restrict,
  check (currency ~ '^[A-Z]{3}$'),
  check (observed_price is null or currency is not null),
  check (num_nonnulls(photo_path, provisional_title, notes, barcode, product_id) > 0)
);
alter table public.discoveries enable row level security;
revoke all on public.discoveries from public, anon, authenticated, service_role;
grant select on public.discoveries to authenticated;
create policy live_read on public.discoveries for select to authenticated using (deleted_at is null and user_id = (select auth.uid()));
grant select, insert, update on public.discoveries to hoard_writer;
create policy internal_read on public.discoveries for select to hoard_writer
  using (user_id = (select hoard_private.caller()) or current_setting('role') = 'hoard_editor');
create policy internal_insert on public.discoveries for insert to hoard_writer
  with check (user_id = (select hoard_private.caller()));
create policy internal_update on public.discoveries for update to hoard_writer
  using (user_id = (select hoard_private.caller())) with check (user_id = (select hoard_private.caller()));
create trigger stamp before insert or update on public.discoveries
  for each row execute function hoard_private.stamp();
create index on public.discoveries (user_id);
create index on public.discoveries (product_id);

create index on public.refunds (user_id, purchase_id, refunded_on);
create index on public.holdings (user_id, release_id, state) where deleted_at is null;
create index on public.entitlements (user_id, release_id, state) where deleted_at is null;
create index on public.purchases (user_id, purchased_on, id) where deleted_at is null;
create index on public.discoveries (user_id, discovered_on, id) where deleted_at is null;
create index on public.discoveries (user_id, barcode) where deleted_at is null and product_id is null and barcode is not null;
