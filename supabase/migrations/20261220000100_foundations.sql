-- These roles have no login or client memberships. Only the RPC owner can write.
create role hoard_editor nologin noinherit;
create role hoard_writer nologin noinherit;
grant hoard_writer, hoard_editor to postgres;
create schema hoard_private;
revoke all on schema hoard_private from public, anon, authenticated;
grant usage on schema hoard_private to hoard_writer;
grant usage on schema public to hoard_writer, hoard_editor;
-- Resolve the Supabase helper at definition time without granting auth schema access.
create function hoard_private.caller() returns uuid language sql stable
  set search_path = '' return auth.uid();
revoke all on function hoard_private.caller() from public, anon, authenticated;
grant execute on function hoard_private.caller() to hoard_writer;

create function hoard_private.stamp() returns trigger
language plpgsql set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    new.created_at := clock_timestamp();
    new.version := 1;
  else
    if new.id <> old.id or new.created_at is distinct from old.created_at
       or (to_jsonb(new)->'user_id') is distinct from (to_jsonb(old)->'user_id') then
      raise exception 'Immutable identity';
    end if;
    new.version := old.version + 1;
  end if;
  new.updated_at := clock_timestamp();
  return new;
end $$;
revoke all on function hoard_private.stamp() from public, anon, authenticated;
