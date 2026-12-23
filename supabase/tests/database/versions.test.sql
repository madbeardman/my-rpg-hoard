begin;
\ir ../helpers/fixtures.inc
select plan(26);

select ok((select version=1 and created_at is not null and updated_at>=created_at from discoveries where id=pg_temp.id(57)), 'Server metadata initialised');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":1,"action":"update","values":{"created_at":"2020-01-01"}}]}'))$$, 'P0001', null::text, 'Reject forged created_at');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":1,"action":"update","values":{"updated_at":"2020-01-01"}}]}'))$$, 'P0001', null::text, 'Reject forged updated_at');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":1,"action":"update","values":{"deleted_at":"2020-01-01"}}]}'))$$, 'P0001', null::text, 'Reject forged deleted_at');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":1,"action":"update","values":{"version":55}}]}'))$$, 'P0001', null::text, 'Reject forged version');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":1,"action":"update","values":{"user_id":"@002"}}]}'))$$, 'P0001', null::text, 'Reject forged user_id');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":1,"action":"update","values":{"id":"@002"}}]}'))$$, 'P0001', null::text, 'Reject forged id');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@061","values":{"notes":"test","version":4}}]}'))$$, 'P0001', null::text, 'Cannot create with version');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":1,"action":"update","values":{"product_id":"@999"}}]}'))$$, 'P0001', null::text, 'Orphan discovery link');
select lives_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":1,"action":"update","values":{"product_id":"@020"}}]}'))$$, 'Resolve observation');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":1,"action":"update","values":{"notes":"stale"}}]}'))$$, 'P0001', null::text, 'Reject stale edit');
select lives_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":2,"action":"delete"}]}'))$$, 'Tombstone');
select ok((not exists(select from discoveries where id=pg_temp.id(57))), 'Deleted observations hidden');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":3,"action":"update","values":{"notes":"revive"}}]}'))$$, 'P0001', null::text, 'Update cannot revive');
select throws_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":2,"action":"restore"}]}'))$$, 'P0001', null::text, 'Stale restore');
select lives_ok($$select public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","expected_version":3,"action":"restore"}]}'))$$, 'Restore same identity');
select ok((select version=4 and barcode='00001' and product_id=pg_temp.id(20) from discoveries where id=pg_temp.id(57)), 'Metadata and original evidence retained');
select lives_ok($$select public.save_preferences(pg_temp.data('{"preferences":[{"id":"@056","expected_version":1,"action":"delete"}]}'))$$, 'Remove preference');
select lives_ok($$select public.save_preferences(pg_temp.data('{"preferences":[{"id":"@061","values":{"product_id":"@020","intent":"needed"}}]}'))$$, 'New preference on released key');
select throws_ok($$select public.save_preferences(pg_temp.data('{"preferences":[{"id":"@056","expected_version":2,"action":"restore"}]}'))$$, 'P0001', null::text, 'Restore detects collision');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@062"}],"purchase_items":[{"id":"@063","values":{"purchase_id":"@062","product_id":"@020"}}]}'))$$, 'New transaction and line');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@062","expected_version":1,"action":"delete"}],"purchase_items":[{"id":"@063","expected_version":1,"action":"delete"}]}'))$$, 'Archive both rows');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchase_items":[{"id":"@063","expected_version":2,"action":"restore"}]}'))$$, 'P0001', null::text, 'No restoration with archived parent');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@062","expected_version":2,"action":"restore"}],"purchase_items":[{"id":"@063","expected_version":2,"action":"restore"}]}'))$$, 'Restore graph together');
reset role;
select throws_ok($$update discoveries set user_id=pg_temp.id(2) where id=pg_temp.id(57)$$, 'P0001', null::text, 'Even trusted edits cannot change ownership');
select throws_ok($$update discoveries set created_at=now() where id=pg_temp.id(57)$$, 'P0001', null::text, 'Immutable creation timestamp');

select * from finish();
rollback;
