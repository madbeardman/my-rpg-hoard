begin;
\ir ../helpers/fixtures.inc
select plan(25);

set local role hoard_editor;
select ok((select count(*)=2 from release_identifiers where lookup_value='00123'), 'Shared barcode and leading zeros');
select ok((select language_tag='fr-ca' from releases where id=pg_temp.id(41)), 'Language casing');
select ok((select count(*)=2 from product_publishers), 'Co-publication');
select ok((select count(*)=2 from product_editions), 'Multiple game editions');
select ok((select count(*)=2 from range_memberships), 'Multiple ranges');
select ok((select count(*)=0 from releases where variant_id=pg_temp.id(31)), 'Absence requires no issue');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"release_identifiers":[{"id":"@061","values":{"release_id":"@040","kind":"ISBN","raw_value":"012345678x"}}]}'))$$, 'P0001', null::text, 'Duplicate ISBN in same namespace');
select lives_ok($$select public.edit_catalogue(pg_temp.data('{"release_identifiers":[{"id":"@061","values":{"release_id":"@040","issuer":"other","kind":"ISBN","raw_value":"012345678x"}}]}'))$$, 'Another issuer is distinct');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"release_identifiers":[{"id":"@062","values":{"release_id":"@040","kind":"barcode","raw_value":"00 123"}}]}'))$$, 'P0001', null::text, 'Reject duplicate barcode');
select lives_ok($$select public.edit_catalogue(pg_temp.data('{"release_identifiers":[{"id":"@063","values":{"release_id":"@040","kind":"publisher","issuer":"example","raw_value":"T-01"}}]}'))$$, 'Publisher code namespace');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@064","values":{"variant_id":"@030","format_id":"@033","issue_key":"original","availability":"current"}}]}'))$$, 'P0001', null::text, 'Duplicate issue key');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@040","expected_version":1,"action":"update","values":{"issue_key":"corrected"}}]}'))$$, 'P0001', null::text, 'Immutable issue key');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@040","expected_version":1,"action":"update","values":{"language_tag":" "}}]}'))$$, 'P0001', null::text, 'Blank language');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@040","expected_version":1,"action":"update","values":{"language_tag":"en_US"}}]}'))$$, 'P0001', null::text, 'Invalid language shape');
select lives_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@040","expected_version":1,"action":"update","values":{"language_tag":null}}]}'))$$, 'Historical unknown language');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"variant_intentions":[{"id":"@065","values":{"variant_id":"@030","state":"confirmed_absent"}}]}'))$$, 'P0001', null::text, 'Published evidence prevents absence');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@066","values":{"variant_id":"@031","format_id":"@033","issue_key":"first","availability":"current"}}]}'))$$, 'P0001', null::text, 'Cannot publish absent variant');
select lives_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@070","values":{"variant_id":"@032","format_id":"@034","issue_key":"issue0","availability":"crowdfunding"}},{"id":"@071","values":{"variant_id":"@032","format_id":"@034","issue_key":"issue1","availability":"preorder"}},{"id":"@072","values":{"variant_id":"@032","format_id":"@034","issue_key":"issue2","availability":"announced"}},{"id":"@073","values":{"variant_id":"@032","format_id":"@034","issue_key":"issue3","availability":"cancelled"}},{"id":"@074","values":{"variant_id":"@032","format_id":"@034","issue_key":"issue4","availability":"unknown"}}]}'))$$, 'Crowdfunding and preorder are not publication');
select lives_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@070","expected_version":1,"action":"update","values":{"availability":"discontinued"}}]}'))$$, 'Discontinued still published');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@070","expected_version":2,"action":"update","values":{"availability":"preorder"}}]}'))$$, 'P0001', null::text, 'Preserve published status');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@071","expected_version":1,"action":"update","values":{"availability":"pledged"}}]}'))$$, 'P0001', null::text, 'Reject fictitious status');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"product_links":[{"id":"@048","expected_version":1,"action":"update","values":{"to_id":"@020"}}]}'))$$, 'P0001', null::text, 'No self link');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"range_memberships":[{"id":"@026","expected_version":1,"action":"delete"}]}'))$$, 'P0001', null::text, 'Reject removing membership required by goal');
select throws_ok($$select public.edit_catalogue(pg_temp.data('{"releases":[{"id":"@040","expected_version":2,"action":"delete"}]}'))$$, 'P0001', null::text, 'Live dependents block catalogue deletion');
select throws_ok($$select * from purchases$$, '42501', null::text, 'Editor cannot inspect private purchases');

select * from finish();
rollback;
