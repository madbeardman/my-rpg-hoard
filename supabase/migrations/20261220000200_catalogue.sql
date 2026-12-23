create table public.publishers (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  name text not null check (name ~ '[^[:space:]]'),
  website text check (website ~ '[^[:space:]]')
);
alter table public.publishers enable row level security;
revoke all on public.publishers from public, anon, authenticated, service_role;
grant select on public.publishers to authenticated;
create policy live_read on public.publishers for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.publishers to hoard_writer;
create policy internal_read on public.publishers for select to hoard_writer
  using (true);
create policy internal_insert on public.publishers for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.publishers for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.publishers
  for each row execute function hoard_private.stamp();
grant select on public.publishers to hoard_editor;
create policy edit_read on public.publishers for select to hoard_editor using (true);

create table public.game_systems (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  name text not null check (name ~ '[^[:space:]]')
);
alter table public.game_systems enable row level security;
revoke all on public.game_systems from public, anon, authenticated, service_role;
grant select on public.game_systems to authenticated;
create policy live_read on public.game_systems for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.game_systems to hoard_writer;
create policy internal_read on public.game_systems for select to hoard_writer
  using (true);
create policy internal_insert on public.game_systems for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.game_systems for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.game_systems
  for each row execute function hoard_private.stamp();
grant select on public.game_systems to hoard_editor;
create policy edit_read on public.game_systems for select to hoard_editor using (true);

create table public.game_editions (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  system_id uuid not null,
  name text not null check (name ~ '[^[:space:]]'),
  foreign key (system_id) references public.game_systems(id) on delete restrict
);
alter table public.game_editions enable row level security;
revoke all on public.game_editions from public, anon, authenticated, service_role;
grant select on public.game_editions to authenticated;
create policy live_read on public.game_editions for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.game_editions to hoard_writer;
create policy internal_read on public.game_editions for select to hoard_writer
  using (true);
create policy internal_insert on public.game_editions for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.game_editions for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.game_editions
  for each row execute function hoard_private.stamp();
grant select on public.game_editions to hoard_editor;
create policy edit_read on public.game_editions for select to hoard_editor using (true);
create unique index on public.game_editions (system_id, name) nulls not distinct where deleted_at is null;
create index on public.game_editions (system_id);

create table public.product_ranges (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  name text not null check (name ~ '[^[:space:]]'),
  publisher_id uuid,
  foreign key (publisher_id) references public.publishers(id) on delete restrict
);
alter table public.product_ranges enable row level security;
revoke all on public.product_ranges from public, anon, authenticated, service_role;
grant select on public.product_ranges to authenticated;
create policy live_read on public.product_ranges for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.product_ranges to hoard_writer;
create policy internal_read on public.product_ranges for select to hoard_writer
  using (true);
create policy internal_insert on public.product_ranges for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.product_ranges for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.product_ranges
  for each row execute function hoard_private.stamp();
grant select on public.product_ranges to hoard_editor;
create policy edit_read on public.product_ranges for select to hoard_editor using (true);
create index on public.product_ranges (publisher_id);

create table public.product_types (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  code text not null check (code ~ '[^[:space:]]'),
  label text not null check (label ~ '[^[:space:]]')
);
alter table public.product_types enable row level security;
revoke all on public.product_types from public, anon, authenticated, service_role;
grant select on public.product_types to authenticated;
create policy live_read on public.product_types for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.product_types to hoard_writer;
create policy internal_read on public.product_types for select to hoard_writer
  using (true);
create policy internal_insert on public.product_types for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.product_types for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.product_types
  for each row execute function hoard_private.stamp();
grant select on public.product_types to hoard_editor;
create policy edit_read on public.product_types for select to hoard_editor using (true);
create unique index on public.product_types (code) nulls not distinct where deleted_at is null;

create table public.products (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  title text not null check (title ~ '[^[:space:]]'),
  subtitle text check (subtitle ~ '[^[:space:]]'),
  description text check (description ~ '[^[:space:]]'),
  type_id uuid,
  foreign key (type_id) references public.product_types(id) on delete restrict
);
alter table public.products enable row level security;
revoke all on public.products from public, anon, authenticated, service_role;
grant select on public.products to authenticated;
create policy live_read on public.products for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.products to hoard_writer;
create policy internal_read on public.products for select to hoard_writer
  using (true);
create policy internal_insert on public.products for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.products for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.products
  for each row execute function hoard_private.stamp();
grant select on public.products to hoard_editor;
create policy edit_read on public.products for select to hoard_editor using (true);
create index on public.products (type_id);

create table public.product_publishers (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  product_id uuid not null,
  publisher_id uuid not null,
  foreign key (product_id) references public.products(id) on delete restrict,
  foreign key (publisher_id) references public.publishers(id) on delete restrict
);
alter table public.product_publishers enable row level security;
revoke all on public.product_publishers from public, anon, authenticated, service_role;
grant select on public.product_publishers to authenticated;
create policy live_read on public.product_publishers for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.product_publishers to hoard_writer;
create policy internal_read on public.product_publishers for select to hoard_writer
  using (true);
create policy internal_insert on public.product_publishers for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.product_publishers for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.product_publishers
  for each row execute function hoard_private.stamp();
grant select on public.product_publishers to hoard_editor;
create policy edit_read on public.product_publishers for select to hoard_editor using (true);
create unique index on public.product_publishers (product_id, publisher_id) nulls not distinct where deleted_at is null;
create index on public.product_publishers (product_id);
create index on public.product_publishers (publisher_id);

create table public.product_editions (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  product_id uuid not null,
  edition_id uuid not null,
  foreign key (product_id) references public.products(id) on delete restrict,
  foreign key (edition_id) references public.game_editions(id) on delete restrict
);
alter table public.product_editions enable row level security;
revoke all on public.product_editions from public, anon, authenticated, service_role;
grant select on public.product_editions to authenticated;
create policy live_read on public.product_editions for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.product_editions to hoard_writer;
create policy internal_read on public.product_editions for select to hoard_writer
  using (true);
create policy internal_insert on public.product_editions for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.product_editions for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.product_editions
  for each row execute function hoard_private.stamp();
grant select on public.product_editions to hoard_editor;
create policy edit_read on public.product_editions for select to hoard_editor using (true);
create unique index on public.product_editions (product_id, edition_id) nulls not distinct where deleted_at is null;
create index on public.product_editions (product_id);
create index on public.product_editions (edition_id);

create table public.range_memberships (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  product_id uuid not null,
  range_id uuid not null,
  foreign key (product_id) references public.products(id) on delete restrict,
  foreign key (range_id) references public.product_ranges(id) on delete restrict
);
alter table public.range_memberships enable row level security;
revoke all on public.range_memberships from public, anon, authenticated, service_role;
grant select on public.range_memberships to authenticated;
create policy live_read on public.range_memberships for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.range_memberships to hoard_writer;
create policy internal_read on public.range_memberships for select to hoard_writer
  using (true);
create policy internal_insert on public.range_memberships for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.range_memberships for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.range_memberships
  for each row execute function hoard_private.stamp();
grant select on public.range_memberships to hoard_editor;
create policy edit_read on public.range_memberships for select to hoard_editor using (true);
create unique index on public.range_memberships (product_id, range_id) nulls not distinct where deleted_at is null;
create index on public.range_memberships (product_id);
create index on public.range_memberships (range_id);

create table public.variant_categories (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  code text not null check (code ~ '[^[:space:]]'),
  label text not null check (label ~ '[^[:space:]]')
);
alter table public.variant_categories enable row level security;
revoke all on public.variant_categories from public, anon, authenticated, service_role;
grant select on public.variant_categories to authenticated;
create policy live_read on public.variant_categories for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.variant_categories to hoard_writer;
create policy internal_read on public.variant_categories for select to hoard_writer
  using (true);
create policy internal_insert on public.variant_categories for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.variant_categories for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.variant_categories
  for each row execute function hoard_private.stamp();
grant select on public.variant_categories to hoard_editor;
create policy edit_read on public.variant_categories for select to hoard_editor using (true);
create unique index on public.variant_categories (code) nulls not distinct where deleted_at is null;

create table public.variants (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  product_id uuid not null,
  label text not null check (label ~ '[^[:space:]]'),
  category_id uuid,
  foreign key (product_id) references public.products(id) on delete restrict,
  foreign key (category_id) references public.variant_categories(id) on delete restrict
);
alter table public.variants enable row level security;
revoke all on public.variants from public, anon, authenticated, service_role;
grant select on public.variants to authenticated;
create policy live_read on public.variants for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.variants to hoard_writer;
create policy internal_read on public.variants for select to hoard_writer
  using (true);
create policy internal_insert on public.variants for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.variants for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.variants
  for each row execute function hoard_private.stamp();
grant select on public.variants to hoard_editor;
create policy edit_read on public.variants for select to hoard_editor using (true);
create unique index on public.variants (product_id, label) nulls not distinct where deleted_at is null;
create index on public.variants (product_id);
create index on public.variants (category_id);

create table public.formats (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  code text not null check (code ~ '[^[:space:]]'),
  label text not null check (label ~ '[^[:space:]]'),
  medium text not null check (medium ~ '[^[:space:]]'),
  check (medium in ('physical', 'digital'))
);
alter table public.formats enable row level security;
revoke all on public.formats from public, anon, authenticated, service_role;
grant select on public.formats to authenticated;
create policy live_read on public.formats for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.formats to hoard_writer;
create policy internal_read on public.formats for select to hoard_writer
  using (true);
create policy internal_insert on public.formats for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.formats for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.formats
  for each row execute function hoard_private.stamp();
grant select on public.formats to hoard_editor;
create policy edit_read on public.formats for select to hoard_editor using (true);
create unique index on public.formats (code) nulls not distinct where deleted_at is null;

create table public.releases (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  variant_id uuid not null,
  format_id uuid not null,
  issue_key text not null check (issue_key ~ '[^[:space:]]'),
  language_tag text check (language_tag ~ '[^[:space:]]'),
  published_on date,
  availability text not null check (availability ~ '[^[:space:]]'),
  source text check (source ~ '[^[:space:]]'),
  confirmed_on date,
  notes text check (notes ~ '[^[:space:]]'),
  foreign key (variant_id) references public.variants(id) on delete restrict,
  foreign key (format_id) references public.formats(id) on delete restrict,
  check (availability in ('announced', 'crowdfunding', 'preorder', 'current', 'out_of_print', 'discontinued', 'cancelled', 'unknown')),
  check (language_tag ~ '^(?:[a-z]{2,8}(-[a-z]{3}){0,3}(-[a-z]{4})?(-([a-z]{2}|[0-9]{3}))?(-([a-z0-9]{5,8}|[0-9][a-z0-9]{3}))*(-[0-9a-wy-z](-[a-z0-9]{2,8})+)*(-x(-[a-z0-9]{1,8})+)?|x(-[a-z0-9]{1,8})+)$')
);
alter table public.releases enable row level security;
revoke all on public.releases from public, anon, authenticated, service_role;
grant select on public.releases to authenticated;
create policy live_read on public.releases for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.releases to hoard_writer;
create policy internal_read on public.releases for select to hoard_writer
  using (true);
create policy internal_insert on public.releases for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.releases for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.releases
  for each row execute function hoard_private.stamp();
grant select on public.releases to hoard_editor;
create policy edit_read on public.releases for select to hoard_editor using (true);
create unique index on public.releases (variant_id, format_id, issue_key) nulls not distinct where deleted_at is null;
create index on public.releases (variant_id);
create index on public.releases (format_id);

create table public.variant_intentions (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  variant_id uuid not null,
  state text not null check (state ~ '[^[:space:]]'),
  source text check (source ~ '[^[:space:]]'),
  confirmed_on date,
  notes text check (notes ~ '[^[:space:]]'),
  foreign key (variant_id) references public.variants(id) on delete restrict,
  check (state in ('unknown', 'announced', 'not_planned', 'confirmed_absent', 'cancelled'))
);
alter table public.variant_intentions enable row level security;
revoke all on public.variant_intentions from public, anon, authenticated, service_role;
grant select on public.variant_intentions to authenticated;
create policy live_read on public.variant_intentions for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.variant_intentions to hoard_writer;
create policy internal_read on public.variant_intentions for select to hoard_writer
  using (true);
create policy internal_insert on public.variant_intentions for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.variant_intentions for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.variant_intentions
  for each row execute function hoard_private.stamp();
grant select on public.variant_intentions to hoard_editor;
create policy edit_read on public.variant_intentions for select to hoard_editor using (true);
create unique index on public.variant_intentions (variant_id) nulls not distinct where deleted_at is null;
create index on public.variant_intentions (variant_id);

create table public.release_identifiers (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  release_id uuid not null,
  kind text not null check (kind ~ '[^[:space:]]'),
  raw_value text not null check (raw_value ~ '[^[:space:]]'),
  lookup_value text not null check (lookup_value ~ '[^[:space:]]'),
  issuer text check (issuer ~ '[^[:space:]]'),
  foreign key (release_id) references public.releases(id) on delete restrict
);
alter table public.release_identifiers enable row level security;
revoke all on public.release_identifiers from public, anon, authenticated, service_role;
grant select on public.release_identifiers to authenticated;
create policy live_read on public.release_identifiers for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.release_identifiers to hoard_writer;
create policy internal_read on public.release_identifiers for select to hoard_writer
  using (true);
create policy internal_insert on public.release_identifiers for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.release_identifiers for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.release_identifiers
  for each row execute function hoard_private.stamp();
grant select on public.release_identifiers to hoard_editor;
create policy edit_read on public.release_identifiers for select to hoard_editor using (true);
create unique index on public.release_identifiers (release_id, kind, lookup_value, issuer) nulls not distinct where deleted_at is null;
create index on public.release_identifiers (release_id);

create table public.release_images (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  release_id uuid not null,
  object_path text not null check (object_path ~ '[^[:space:]]'),
  alt_text text not null check (alt_text ~ '[^[:space:]]'),
  position integer not null,
  foreign key (release_id) references public.releases(id) on delete restrict,
  check (position >= 0)
);
alter table public.release_images enable row level security;
revoke all on public.release_images from public, anon, authenticated, service_role;
grant select on public.release_images to authenticated;
create policy live_read on public.release_images for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.release_images to hoard_writer;
create policy internal_read on public.release_images for select to hoard_writer
  using (true);
create policy internal_insert on public.release_images for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.release_images for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.release_images
  for each row execute function hoard_private.stamp();
grant select on public.release_images to hoard_editor;
create policy edit_read on public.release_images for select to hoard_editor using (true);
create unique index on public.release_images (release_id, position) nulls not distinct where deleted_at is null;
create index on public.release_images (release_id);

create table public.product_links (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null,
  updated_at timestamptz not null,
  version bigint not null check (version > 0),
  deleted_at timestamptz,
  from_id uuid not null,
  to_id uuid not null,
  kind text not null check (kind ~ '[^[:space:]]'),
  notes text check (notes ~ '[^[:space:]]'),
  foreign key (from_id) references public.products(id) on delete restrict,
  foreign key (to_id) references public.products(id) on delete restrict,
  check (kind in ('includes_product', 'overlaps_content', 'requires', 'replaces', 'related')),
  check (from_id <> to_id)
);
alter table public.product_links enable row level security;
revoke all on public.product_links from public, anon, authenticated, service_role;
grant select on public.product_links to authenticated;
create policy live_read on public.product_links for select to authenticated using (deleted_at is null and (select auth.uid()) is not null);
grant select, insert, update on public.product_links to hoard_writer;
create policy internal_read on public.product_links for select to hoard_writer
  using (true);
create policy internal_insert on public.product_links for insert to hoard_writer
  with check (current_setting('role') = 'hoard_editor');
create policy internal_update on public.product_links for update to hoard_writer
  using (current_setting('role') = 'hoard_editor') with check (current_setting('role') = 'hoard_editor');
create trigger stamp before insert or update on public.product_links
  for each row execute function hoard_private.stamp();
grant select on public.product_links to hoard_editor;
create policy edit_read on public.product_links for select to hoard_editor using (true);
create unique index on public.product_links (from_id, to_id, kind) nulls not distinct where deleted_at is null;
create index on public.product_links (from_id);
create index on public.product_links (to_id);

create index on public.release_identifiers (lookup_value, kind, release_id) where deleted_at is null;
create index on public.products (lower(title)) where deleted_at is null;
create index on public.variants (product_id, category_id) where deleted_at is null;
