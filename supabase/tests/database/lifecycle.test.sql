begin;
\ir ../helpers/fixtures.inc
select plan(24);

select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@061","values":{"state":"owned","release_id":"@040"}}]}'))$$, 'Intentional second copy');
select ok((select count(*)=2 from holdings where state='owned'), 'Two owned copies');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@062","values":{"state":"returned","release_id":"@040","received_on":"2025-01-01"}}]}'))$$, 'Initial historical entry');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@062","expected_version":1,"action":"update","values":{"state":"owned"}}]}'))$$, 'P0001', null::text, 'Cannot revive historical copy');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@063","values":{"state":"pledged","release_id":"@040"}}]}'))$$, 'Pledge');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@063","expected_version":1,"action":"update","values":{"state":"ordered"}}]}'))$$, 'Pledge becomes order');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@063","expected_version":2,"action":"update","values":{"state":"awaiting_release"}}]}'))$$, 'Await release');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@063","expected_version":3,"action":"update","values":{"state":"cancelled"}}]}'))$$, 'Cancel before receipt');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@063","expected_version":4,"action":"update","values":{"state":"owned"}}]}'))$$, 'P0001', null::text, 'Cancelled cannot arrive');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@064","values":{"state":"ordered","release_id":"@040","received_on":"2025-01-01"}}]}'))$$, 'P0001', null::text, 'Pending receipt date forbidden');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@054","expected_version":1,"action":"update","values":{"state":"sold","state_changed_on":"2024-01-01"}}]}'))$$, 'P0001', null::text, 'Invalid exit date');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@054","expected_version":1,"action":"update","values":{"state":"sold","state_changed_on":"2026-01-01"}}]}'))$$, 'Sold');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@054","expected_version":2,"action":"update","values":{"received_on":null}}]}'))$$, 'P0001', null::text, 'Historical receipt preserved');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@054","expected_version":2,"action":"update","values":{"item_id":null}}]}'))$$, 'P0001', null::text, 'Purchase reference preserved');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@061","expected_version":1,"action":"update","values":{"state":"cancelled"}}]}'))$$, 'P0001', null::text, 'Owned cannot cancel');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@061","expected_version":1,"action":"update","values":{"state":"returned"}}]}'))$$, 'Return without refund');
select ok((select count(*)=1 from refunds), 'No synthetic repayment');
select ok((not exists(select from holdings where state='owned')), 'No current copies after exits');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@070","values":{"state":"owned","release_id":"@040"}}]}'))$$, 'Record copy before gifted');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@070","expected_version":1,"action":"update","values":{"state":"gifted"}}]}'))$$, 'Owned to gifted');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@071","values":{"state":"owned","release_id":"@040"}}]}'))$$, 'Record copy before lost');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@071","expected_version":1,"action":"update","values":{"state":"lost"}}]}'))$$, 'Owned to lost');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@072","values":{"state":"owned","release_id":"@040"}}]}'))$$, 'Record copy before disposed');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@072","expected_version":1,"action":"update","values":{"state":"disposed"}}]}'))$$, 'Owned to disposed');

select * from finish();
rollback;
