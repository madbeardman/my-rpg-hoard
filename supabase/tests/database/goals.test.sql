begin;
\ir ../helpers/fixtures.inc
select plan(25);

select throws_ok($$select public.save_preferences(pg_temp.data('{"preferences":[{"id":"@061","values":{"product_id":"@020","intent":"needed"}}]}'))$$, 'P0001', null::text, 'Duplicate preference');
select lives_ok($$select public.save_preferences(pg_temp.data('{"preferences":[{"id":"@061","values":{"product_id":"@020","intent":"needed","medium":"physical"}}]}'))$$, 'Product and medium');
select lives_ok($$select public.save_preferences(pg_temp.data('{"preferences":[{"id":"@062","values":{"release_id":"@040","intent":"interested"}}]}'))$$, 'Release only');
select throws_ok($$select public.save_preferences(pg_temp.data('{"preferences":[{"id":"@062","expected_version":1,"action":"update","values":{"medium":"physical"}}]}'))$$, 'P0001', null::text, 'Release cannot select medium');
select throws_ok($$select public.save_preferences(pg_temp.data('{"preferences":[{"id":"@062","expected_version":1,"action":"update","values":{"product_id":"@020"}}]}'))$$, 'P0001', null::text, 'No conflicting targets');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goal_titles":[{"id":"@059","expected_version":1,"action":"delete"}]}'))$$, 'P0001', null::text, 'Missing selection');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goal_variants":[{"id":"@060","expected_version":1,"action":"delete"}]}'))$$, 'P0001', null::text, 'Missing preferred variant');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goal_titles":[{"id":"@059","expected_version":1,"action":"update","values":{"product_id":"@021"}}]}'))$$, 'P0001', null::text, 'Outside range');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goal_variants":[{"id":"@065","values":{"goal_id":"@058","rank":2,"category_id":"@028","role":"alternative","fallback":"confirmed_absent"}}]}'))$$, 'P0001', null::text, 'Exclusive rejects alternative');
select lives_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@058","expected_version":1,"action":"update","values":{"strategy":"preferred"}}],"goal_variants":[{"id":"@065","values":{"goal_id":"@058","rank":2,"category_id":"@028","role":"alternative","fallback":"confirmed_absent"}}]}'))$$, 'Strategy change with alternative');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goal_variants":[{"id":"@065","expected_version":1,"action":"update","values":{"rank":1}}]}'))$$, 'P0001', null::text, 'Rank collision');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goal_variants":[{"id":"@065","expected_version":1,"action":"update","values":{"variant_id":"@031"}}]}'))$$, 'P0001', null::text, 'Selector conflict');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goal_variants":[{"id":"@065","expected_version":1,"action":"update","values":{"fallback":null}}]}'))$$, 'P0001', null::text, 'Alternative needs fallback');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goal_variants":[{"id":"@060","expected_version":1,"action":"update","values":{"fallback":"always"}}]}'))$$, 'P0001', null::text, 'Preferred cannot have fallback');
select lives_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@070","values":{"edition_id":"@014","priority":2,"strategy":"any","activity":"active","scope":"all_titles","medium_rule":"both"}}]}'))$$, 'Allow all titles in edition');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@070","expected_version":1,"action":"update","values":{"range_id":"@016"}}]}'))$$, 'P0001', null::text, 'Two parents');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@070","expected_version":1,"action":"update","values":{"edition_id":null}}]}'))$$, 'P0001', null::text, 'No parents');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@070","expected_version":1,"action":"update","values":{"priority":-1}}]}'))$$, 'P0001', null::text, 'Negative priority');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@070","expected_version":1,"action":"update","values":{"priority":1}}]}'))$$, 'P0001', null::text, 'Priority already exists');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@070","expected_version":1,"action":"update","values":{"scope":"selected_titles"}}]}'))$$, 'P0001', null::text, 'Missing selected titles');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@070","expected_version":1,"action":"update","values":{"strategy":"preferred"}}]}'))$$, 'P0001', null::text, 'Missing preferred choice');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@070","expected_version":1,"action":"update","values":{"scope":"all_physical_titles","medium_rule":"digital_only"}}]}'))$$, 'P0001', null::text, 'Wrong medium');
select throws_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@070","expected_version":1,"action":"update","values":{"scope":"all_variants","strategy":"exclusive"}}]}'))$$, 'P0001', null::text, 'All variants with exclusive');
select lives_ok($$select public.configure_goals(pg_temp.data('{"goals":[{"id":"@058","expected_version":2,"action":"update","values":{"scope":"all_titles","strategy":"any"}}],"goal_titles":[{"id":"@059","expected_version":1,"action":"delete"}],"goal_variants":[{"id":"@065","expected_version":1,"action":"delete"},{"id":"@060","expected_version":1,"action":"delete"}]}'))$$, 'Replace selected set and choices together');
select ok((select version=3 from goals where id=pg_temp.id(58)), 'Only accepted versions counted');

select * from finish();
rollback;
