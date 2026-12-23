begin;
\ir ../helpers/fixtures.inc
-- Use real database roles for all probes. Fixtures belong only to A.
reset role;
create temporary table targets (tbl text, rpc text, row_no int, field text, val jsonb);
insert into targets values
 ('purchases','record_acquisitions',50,'notes','"changed"'),
 ('refunds','record_acquisitions',53,'amount','1'),
 ('purchase_items','record_acquisitions',51,'price','1'),
 ('holdings','record_acquisitions',54,'state','"returned"'),
 ('entitlements','record_acquisitions',55,'state','"revoked"'),
 ('preferences','save_preferences',56,'intent','"needed"'),
 ('discoveries','save_discoveries',57,'notes','"changed"'),
 ('goals','configure_goals',58,'activity','"paused"'),
 ('goal_titles','configure_goals',59,'product_id',to_jsonb(pg_temp.id(20))),
 ('goal_variants','configure_goals',60,'rank','2');
grant select on targets to anon, authenticated;
create temporary table catalog as select tablename as tbl from pg_tables
 where schemaname='public' and tablename not in (select tbl from targets);
grant select on catalog to anon, authenticated;
create function pg_temp.probe(t text, f text, n int, patch jsonb, act text)
returns text language sql as $$
  select format('select public.%I(%L::jsonb)',f,jsonb_build_object(t,jsonb_build_array(
    jsonb_build_object('id',pg_temp.id(n),'action',act,'expected_version',1,'values',patch))))
$$;
select plan(314);
set local role anon;
select throws_ok(format('select * from public.%I',tbl),'42501',null::text,'Anonymous read denied '||tbl)
 from (select tbl from targets union all select tbl from catalog) s;
select throws_ok(format('insert into public.%I default values',tbl),'42501',null::text,'Anonymous insert denied '||tbl)
 from (select tbl from targets union all select tbl from catalog) s;
select throws_ok(format('update public.%I set version=9',tbl),'42501',null::text,'Anonymous update denied '||tbl)
 from (select tbl from targets union all select tbl from catalog) s;
select throws_ok(format('delete from public.%I',tbl),'42501',null::text,'Anonymous delete denied '||tbl)
 from (select tbl from targets union all select tbl from catalog) s;
select throws_ok(format('select public.%I(''{}'')',rpc),'42501',null::text,'Anonymous cannot invoke '||rpc)
 from (select distinct rpc from targets union select 'edit_catalogue') s;

set local role authenticated;
set local request.jwt.claim.sub = '22222222-2222-4222-8222-000000000002';
set local request.jwt.claims = '{"user_metadata":{"editor":true}}';
select is_empty(format('select id from public.%I',tbl),'Collector B sees no A rows in '||tbl) from targets;
select isnt_empty(format('select id from public.%I',tbl),'Collector B reads catalogue '||tbl) from catalog;
select throws_ok(format('insert into public.%I default values',tbl),'42501',null::text,'Direct insert denied '||tbl)
 from (select tbl from targets union all select tbl from catalog) s;
select throws_ok(format('update public.%I set version=2',tbl),'42501',null::text,'Direct update denied '||tbl)
 from (select tbl from targets union all select tbl from catalog) s;
select throws_ok(format('delete from public.%I',tbl),'42501',null::text,'Hard delete denied '||tbl)
 from (select tbl from targets union all select tbl from catalog) s;
select throws_ok(format('update public.%I set user_id=auth.uid()',tbl),'42501',null::text,'Reassign denied '||tbl) from targets;
select throws_ok(pg_temp.probe(tbl,rpc,row_no,jsonb_build_object(field,val),'update'),'P0001',null::text,
 'Valid patch rejected against foreign '||tbl) from targets;
select throws_ok(pg_temp.probe(tbl,rpc,row_no,'{}','delete'),'P0001',null::text,'Cannot archive foreign '||tbl) from targets;
select throws_ok(pg_temp.probe(tbl,rpc,row_no,'{}','restore'),'P0001',null::text,'Cannot restore foreign '||tbl) from targets;
select throws_ok(format('select public.%I(%L::jsonb)',rpc,jsonb_build_object(tbl,jsonb_build_array(
 jsonb_build_object('id',pg_temp.id(row_no+200),'values',jsonb_build_object('user_id',pg_temp.id(1)))))),
 'P0001',null::text,'Insert with forged owner denied '||tbl) from targets;
select throws_ok($$select public.edit_catalogue('{}')$$,'42501',null::text,'User metadata cannot grant editor');
select throws_ok($$select hoard_private.validate_graph(null)$$,'42501',null::text,'No access to internal validators');
select ok(not pg_has_role(current_user,'hoard_writer','member') and not pg_has_role('authenticator','hoard_writer','member'),'No membership in writer');
select ok(not pg_has_role(current_user,'hoard_editor','member') and not pg_has_role('authenticator','hoard_editor','member'),'No membership in editor');

select throws_ok(format('select public.%I(%L::jsonb)',rpc,pg_temp.data(payload)),
 'P0001',null::text,'Cross-owner parent rejected '||ref)
from (values
 ('refund-purchase','record_acquisitions','{"refunds":[{"id":"@201","values":{"purchase_id":"@050","amount":1,"refunded_on":"2026-01-01"}}]}'),
 ('line-purchase','record_acquisitions','{"purchase_items":[{"id":"@202","values":{"purchase_id":"@050","release_id":"@040"}}]}'),
 ('holding-line','record_acquisitions','{"holdings":[{"id":"@203","values":{"release_id":"@040","item_id":"@051","state":"owned"}}]}'),
 ('holding-right','record_acquisitions','{"holdings":[{"id":"@204","values":{"release_id":"@042","entitlement_id":"@055","state":"owned"}}]}'),
 ('right-line','record_acquisitions','{"entitlements":[{"id":"@205","values":{"release_id":"@042","item_id":"@052","state":"awaiting_claim"}}]}'),
 ('selection-goal','configure_goals','{"goal_titles":[{"id":"@206","values":{"goal_id":"@058","product_id":"@020"}}]}'),
 ('choice-goal','configure_goals','{"goal_variants":[{"id":"@207","values":{"goal_id":"@058","variant_id":"@031","rank":1,"role":"preferred"}}]}')
) as cases(ref,rpc,payload);
select is_empty(format('select id from public.%I',tbl),'No unintended B side effects in '||tbl) from targets;
select lives_ok($$select public.save_preferences(pg_temp.data('{"preferences":[{"id":"@250","values":{"product_id":"@020","intent":"needed"}}]}'))$$,
 'B can independently prefer same product');
set local request.jwt.claim.sub = '22222222-2222-4222-8222-000000000001';
select isnt_empty(format('select id from public.%I where id=%L and version=1 and user_id=auth.uid()',tbl,pg_temp.id(row_no)),
 'Original A row unchanged in '||tbl) from targets;
select throws_ok(pg_temp.probe(tbl,rpc,row_no,jsonb_build_object('user_id',pg_temp.id(2)),'update'),
 'P0001',null::text,'Cannot transfer own '||tbl) from targets;
select is((select count(*) from preferences),1::bigint,'A cannot see B preference');
reset role;
select * from finish();
rollback;
