begin;
\ir ../helpers/fixtures.inc
select plan(35);

select lives_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@061","values":{"purchase_id":"@050","amount":5,"refunded_on":"2026-01-01"}},{"id":"@062","values":{"purchase_id":"@050","amount":5,"refunded_on":"2026-01-01"}}]}'))$$, 'Two equal partial repayments in one day');
select ok((select total=40 from purchases where id=pg_temp.id(50)), 'Original total preserved');
select ok((select state='owned' from holdings where id=pg_temp.id(54)), 'Partial refunds keep ownership');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@063","values":{"purchase_id":"@050","amount":26,"refunded_on":"2026-01-01"}}]}'))$$, 'P0001', null::text, 'Cannot count receipt and lines twice');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@063","values":{"purchase_id":"@050","amount":25,"refunded_on":"2026-01-01"}}]}'))$$, 'Complete repayment');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@063","expected_version":1,"action":"update","values":{"amount":26}}]}'))$$, 'P0001', null::text, 'Increasing existing refund revalidates cap');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@063","expected_version":1,"action":"delete"}]}'))$$, 'Refund tombstone');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@064","values":{"purchase_id":"@050","amount":1,"refunded_on":"2026-01-01"}}]}'))$$, 'Use remaining headroom');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@063","expected_version":2,"action":"restore"}]}'))$$, 'P0001', null::text, 'Restore rechecks cap');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@065","values":{"purchase_id":"@050","amount":0,"refunded_on":"2026-01-01"}}]}'))$$, 'P0001', null::text, 'Reject refund 0');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@065","values":{"purchase_id":"@050","amount":-1,"refunded_on":"2026-01-01"}}]}'))$$, 'P0001', null::text, 'Reject refund -1');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@065","values":{"purchase_id":"@050","amount":"NaN","refunded_on":"2026-01-01"}}]}'))$$, 'P0001', null::text, 'Reject refund NaN');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"refunds":[{"id":"@065","values":{"purchase_id":"@050","amount":"Infinity","refunded_on":"2026-01-01"}}]}'))$$, 'P0001', null::text, 'Reject refund Infinity');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@070","values":{"total":4}}]}'))$$, 'P0001', null::text, 'No currency for known total');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@050","expected_version":1,"action":"update","values":{"total":41}}]}'))$$, 'P0001', null::text, 'Cannot rewrite receipt total');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@050","expected_version":1,"action":"update","values":{"currency":"USD"}}]}'))$$, 'P0001', null::text, 'Cannot switch currency');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@070","values":{"currency":"GBP"}}],"refunds":[{"id":"@071","values":{"purchase_id":"@070","amount":10,"refunded_on":"2026-01-01"}}]}'))$$, 'Unknown gross allows refund evidence');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@070","expected_version":1,"action":"update","values":{"total":9}}]}'))$$, 'P0001', null::text, 'Insufficient later total');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"purchase_items":[{"id":"@072","values":{"purchase_id":"@070","release_id":"@040"}}]}'))$$, 'Unknown line price');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchase_items":[{"id":"@072","expected_version":1,"action":"update","values":{"price":9}}]}'))$$, 'P0001', null::text, 'Insufficient line subtotal');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"purchase_items":[{"id":"@072","expected_version":1,"action":"update","values":{"price":6}},{"id":"@073","values":{"purchase_id":"@070","release_id":"@040","price":4}}]}'))$$, 'Two lines covering refund');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchase_items":[{"id":"@073","expected_version":1,"action":"delete"}]}'))$$, 'P0001', null::text, 'Deleting a contributing line fails');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchase_items":[{"id":"@072","expected_version":2,"action":"update","values":{"price":3}}]}'))$$, 'P0001', null::text, 'Lowering line price fails');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchase_items":[{"id":"@072","expected_version":2,"action":"update","values":{"price":null}}]}'))$$, 'P0001', null::text, 'Cannot blank a known subtotal under a refund');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchase_items":[{"id":"@072","expected_version":2,"action":"delete"},{"id":"@073","expected_version":1,"action":"delete"}]}'))$$, 'P0001', null::text, 'Cannot hide whole subtotal under refunds');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@070","expected_version":1,"action":"update","values":{"total":15}}]}'))$$, 'Known total overrides allocations');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchase_items":[{"id":"@051","expected_version":1,"action":"update","values":{"product_id":"@021"}}]}'))$$, 'P0001', null::text, 'Title resolution to wrong title');
select lives_ok($$select public.record_acquisitions(pg_temp.data('{"purchase_items":[{"id":"@051","expected_version":1,"action":"update","values":{"product_id":null,"release_id":"@040"}}]}'))$$, 'Resolve to matching issue');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@050","expected_version":1,"action":"delete"}]}'))$$, 'P0001', null::text, 'Parent cannot disappear with live children');
select throws_ok($$select public.record_acquisitions(pg_temp.data('{"purchases":[{"id":"@080","values":{"currency":"USD"}}],"refunds":[{"id":"@081","values":{"purchase_id":"@080","amount":-5,"refunded_on":"2026-01-01"}}]}'))$$, 'P0001', null::text, 'Invalid child rolls back purchase');
select ok((not exists(select from purchases where id=pg_temp.id(80))), 'No partial receipt');

select lives_ok($$select record_acquisitions(pg_temp.data('{
 "purchases":[{"id":"@090","values":{"currency":"GBP"}}],
 "purchase_items":[{"id":"@091","values":{"purchase_id":"@090","release_id":"@040","price":15}},
                   {"id":"@092","values":{"purchase_id":"@090","release_id":"@040"}}]
}'))$$,'Mixed known and unknown prices');
select lives_ok($$select record_acquisitions(pg_temp.data('{
 "purchase_items":[{"id":"@092","action":"delete","expected_version":1}],
 "refunds":[{"id":"@093","values":{"purchase_id":"@090","amount":12,"refunded_on":"2026-02-01"}}]
}'))$$,'Refund against known live subtotal');
select throws_ok($$select record_acquisitions(pg_temp.data('{
 "purchase_items":[{"id":"@092","action":"restore","expected_version":2}]
}'))$$,'P0001',null::text,'Restore cannot hide known refund limit');
select is((select version from purchases where id=pg_temp.id(90)),1::bigint,'Child writes leave receipt metadata intact');
select * from finish();
rollback;
