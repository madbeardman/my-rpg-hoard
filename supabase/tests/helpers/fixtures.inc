-- Synthetic only. Include inside an enclosing transaction.
set local search_path = public, extensions;
grant usage on schema extensions to hoard_editor, anon, authenticated;
create function pg_temp.id(n integer) returns uuid language sql immutable as $$
  select ('22222222-2222-4222-8222-' || lpad(n::text,12,'0'))::uuid
$$;
-- Expand @001 style literals to stable UUIDs in fixture JSON.
create function pg_temp.data(s text) returns jsonb language sql immutable as $$
  select regexp_replace(s,'@([0-9]{3})','22222222-2222-4222-8222-000000000\1','g')::jsonb
$$;

insert into auth.users(id) values (pg_temp.id(1)),(pg_temp.id(2));
set local role hoard_editor;
do $setup$
begin
  perform public.edit_catalogue(pg_temp.data('{
    "publishers":[{"id":"@010","values":{"name":"Example North"}},{"id":"@011","values":{"name":"Example South"}}],
    "game_systems":[{"id":"@012","values":{"name":"Alpha"}},{"id":"@013","values":{"name":"Beta"}}],
    "game_editions":[{"id":"@014","values":{"system_id":"@012","name":"First"}},{"id":"@015","values":{"system_id":"@013","name":"Second"}}],
    "product_ranges":[{"id":"@016","values":{"publisher_id":"@010","name":"Test range"}},{"id":"@017","values":{"name":"Other"}}],
    "product_types":[{"id":"@018","values":{"code":"book","label":"Test book"}}],
    "products":[{"id":"@020","values":{"title":"Example guide","type_id":"@018"}},{"id":"@021","values":{"title":"Another work"}}],
    "product_publishers":[{"id":"@022","values":{"product_id":"@020","publisher_id":"@010"}},{"id":"@023","values":{"product_id":"@020","publisher_id":"@011"}}],
    "product_editions":[{"id":"@024","values":{"product_id":"@020","edition_id":"@014"}},{"id":"@025","values":{"product_id":"@020","edition_id":"@015"}}],
    "range_memberships":[{"id":"@026","values":{"product_id":"@020","range_id":"@016"}},{"id":"@027","values":{"product_id":"@020","range_id":"@017"}}],
    "variant_categories":[{"id":"@028","values":{"code":"sketch","label":"Sketch"}}],
    "variants":[{"id":"@030","values":{"product_id":"@020","label":"Standard"}},{"id":"@031","values":{"product_id":"@020","label":"Sketch","category_id":"@028"}},{"id":"@032","values":{"product_id":"@021","label":"Rare"}}],
    "formats":[{"id":"@033","values":{"code":"hard","label":"Hardcover","medium":"physical"}},{"id":"@034","values":{"code":"pdf","label":"PDF","medium":"digital"}}],
    "releases":[{"id":"@040","values":{"variant_id":"@030","format_id":"@033","issue_key":"original","availability":"out_of_print"}},
                {"id":"@041","values":{"variant_id":"@030","format_id":"@033","issue_key":"translation","language_tag":"fr-CA","availability":"current"}},
                {"id":"@042","values":{"variant_id":"@030","format_id":"@034","issue_key":"first","availability":"current"}}],
    "variant_intentions":[{"id":"@043","values":{"variant_id":"@031","state":"confirmed_absent"}}],
    "release_identifiers":[{"id":"@044","values":{"release_id":"@040","kind":"barcode","raw_value":"00123"}},
      {"id":"@045","values":{"release_id":"@041","kind":"barcode","raw_value":"00123"}},
      {"id":"@046","values":{"release_id":"@040","kind":"isbn","raw_value":"0-12345678-X"}}],
    "release_images":[{"id":"@047","values":{"release_id":"@040","object_path":"test/cover","alt_text":"Cover","position":0}}],
    "product_links":[{"id":"@048","values":{"from_id":"@020","to_id":"@021","kind":"related"}}]
  }'));
end
$setup$;
set local role authenticated;
set local request.jwt.claim.sub = '22222222-2222-4222-8222-000000000001';
do $setup$
begin
  perform public.record_acquisitions(pg_temp.data('{
    "purchases":[{"id":"@050","values":{"currency":"GBP","total":40}}],
    "purchase_items":[{"id":"@051","values":{"purchase_id":"@050","product_id":"@020","price":40}},
                      {"id":"@052","values":{"purchase_id":"@050","release_id":"@042","price":0,"method":"bits_and_mortar"}}],
    "refunds":[{"id":"@053","values":{"purchase_id":"@050","amount":5,"refunded_on":"2026-01-01"}}],
    "holdings":[{"id":"@054","values":{"release_id":"@040","item_id":"@051","state":"owned","received_on":"2025-12-01"}}],
    "entitlements":[{"id":"@055","values":{"release_id":"@042","item_id":"@052","state":"awaiting_claim"}}]
  }'));
  perform public.save_preferences(pg_temp.data('{"preferences":[{"id":"@056","values":{"product_id":"@020","intent":"wanted"}}]}'));
  perform public.save_discoveries(pg_temp.data('{"discoveries":[{"id":"@057","values":{"barcode":"00001"}}]}'));
  perform public.configure_goals(pg_temp.data('{
    "goals":[{"id":"@058","values":{"range_id":"@016","scope":"selected_titles","activity":"active","medium_rule":"either","strategy":"exclusive","priority":1}}],
    "goal_titles":[{"id":"@059","values":{"goal_id":"@058","product_id":"@020"}}],
    "goal_variants":[{"id":"@060","values":{"goal_id":"@058","variant_id":"@031","rank":1,"role":"preferred"}}]
  }'));
end
$setup$;
