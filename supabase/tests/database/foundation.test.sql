begin;
create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;
select plan(2);
select is(current_database(), 'postgres'::name, 'Connected to the local postgres database');
select ok(current_setting('server_version_num')::int >= 170000, 'PostgreSQL 17 or newer');
select * from finish();
rollback;
