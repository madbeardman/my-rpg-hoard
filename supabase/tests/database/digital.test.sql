begin;
\ir ../helpers/fixtures.inc
select plan(20);

select ok((not exists(select from holdings where release_id=pg_temp.id(42))), 'Only physical copy owned');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@061","values":{"state":"awaiting_claim","release_id":"@040"}}]}'))$$, 'P0001', null::text, 'No physical entitlement');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@062","values":{"state":"owned","release_id":"@042","item_id":"@052"}}]}'))$$, 'P0001', null::text, 'Source already grants a right');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@055","expected_version":1,"action":"update","values":{"state":"fulfilled"}}]}'))$$, 'P0001', null::text, 'Fulfilment requires holding');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@055","expected_version":1,"action":"update","values":{"state":"fulfilled"}}],"holdings":[{"id":"@062","values":{"state":"owned","release_id":"@040","entitlement_id":"@055"}}]}'))$$, 'P0001', null::text, 'Mismatched issue');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@055","expected_version":1,"action":"update","values":{"state":"fulfilled"}}],"holdings":[{"id":"@062","values":{"state":"ordered","release_id":"@042","entitlement_id":"@055"}}]}'))$$, 'P0001', null::text, 'Cannot claim as pending');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@055","expected_version":1,"action":"update","values":{"state":"fulfilled"}}],"holdings":[{"id":"@062","values":{"state":"disposed","release_id":"@042","entitlement_id":"@055"}}]}'))$$, 'P0001', null::text, 'Pending claim cannot skip receipt');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@055","expected_version":1,"action":"update","values":{"state":"fulfilled"}}],"holdings":[{"id":"@062","values":{"state":"owned","release_id":"@042","entitlement_id":"@055"}}]}'))$$, 'Atomic claim');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@055","expected_version":1,"action":"update","values":{"state":"fulfilled"}}],"holdings":[{"id":"@063","values":{"state":"owned","release_id":"@042","entitlement_id":"@055"}}]}'))$$, 'P0001', null::text, 'No replay');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@063","values":{"state":"owned","release_id":"@042","entitlement_id":"@055"}}]}'))$$, 'P0001', null::text, 'No second claim');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@062","expected_version":1,"action":"delete"}]}'))$$, 'P0001', null::text, 'No one-sided tombstone');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@055","expected_version":2,"action":"update","values":{"state":"awaiting_claim"}}]}'))$$, 'P0001', null::text, 'No reopening after fulfilment');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"holdings":[{"id":"@062","expected_version":1,"action":"update","values":{"state":"disposed"}}]}'))$$, 'Historical disposal');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@055","expected_version":2,"action":"delete"}],"holdings":[{"id":"@062","expected_version":2,"action":"delete"}]}'))$$, 'Archive both');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@063","values":{"state":"awaiting_claim","release_id":"@042","item_id":"@052"}}]}'))$$, 'P0001', null::text, 'Archive does not release item');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@055","expected_version":3,"action":"restore"}],"holdings":[{"id":"@062","expected_version":3,"action":"restore"}]}'))$$, 'Restore both');
select ok((select state='disposed' from holdings where id=pg_temp.id(62)), 'Claim remains historical');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@065","values":{"state":"awaiting_release","release_id":"@042"}}]}'))$$, 'Complimentary right');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@065","expected_version":1,"action":"update","values":{"state":"revoked"}}]}'))$$, 'Revoke');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"entitlements":[{"id":"@065","expected_version":2,"action":"update","values":{"state":"awaiting_claim"}}]}'))$$, 'P0001', null::text, 'Cannot revive revoked');

select * from finish();
rollback;
