begin;
\ir ../helpers/fixtures.inc
reset role;
select plan(8);
select is(count(*),27::bigint,'Exactly 27 RLS tables') from pg_class
 where relnamespace='public'::regnamespace and relkind='r' and relrowsecurity;
select is(count(*),47::bigint,'All 47 references restrict hard deletion') from pg_constraint
 where connamespace='public'::regnamespace and contype='f' and confdeltype='r';
select is(count(*),7::bigint,'All personal parent FKs are composite') from pg_constraint
 where connamespace='public'::regnamespace and contype='f' and cardinality(conkey)=2;
select is(count(*),27::bigint,'All tables have live SELECT policies') from pg_policies
 where schemaname='public' and policyname='live_read';
select is(count(*),5::bigint,'Only approved RPCs have writer privileges and fixed paths') from pg_proc
 where pronamespace='public'::regnamespace and proowner='hoard_writer'::regrole
 and prosecdef and 'search_path=""'=any(proconfig);
select ok(not exists (select from pg_roles where rolname in ('hoard_writer','hoard_editor')
 and (rolcanlogin or rolbypassrls or rolsuper)),'Restricted roles');
select is(count(*),27::bigint,'All writer update policies have USING and WITH CHECK') from pg_policies
 where schemaname='public' and policyname='internal_update' and qual is not null and with_check is not null;
select is(count(*),27::bigint,'All tables have server metadata columns') from (select table_name from information_schema.columns
 where table_schema='public' and column_name in ('id','created_at','updated_at','deleted_at','version') group by table_name having count(*)=5) t;
select * from finish();
rollback;
