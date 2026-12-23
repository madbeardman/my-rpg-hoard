# Database specification · Step 2C

**Implemented locally.** 27 tables — 17 shared and 10 personal, including refunds. PostgreSQL 17 is the authority. SQLite will eventually cache the collector's working set. See the [migrations](../../supabase/migrations) and [operation contracts](database-operations.md).

[Relationship diagram](#relationship-diagram) · [Collection rules](collection-rules.md) · [Security, sync and tests](database-operations.md) · [Decisions](../decisions/003-database.md)

## Reading the schema

Names in the tables below are SQL identifiers. Columns are required unless followed by `?`. An arrow declares a foreign key to the target's id. Each reference is many-to-one unless a unique key narrows it. All tables, including links, have these additional columns.

| Column | PostgreSQL type | Contract |
| --- | --- | --- |
| id | uuid | Primary key, supplied by writer as random UUID v4 before first save |
| created_at | timestamptz | Server time on insert, immutable |
| updated_at | timestamptz | Server time on every accepted write |
| version | bigint | Starts at 1, positive, incremented by server on change |
| deleted_at | timestamptz? | Null while live, set only through authorised delete operation |

All personal tables additionally require `user_id uuid → auth.users`, immutable and assigned from the authenticated identity. Give each personal parent a unique key on `(user_id,id)`. Every personal-to-personal arrow is a composite FK using the same user_id. Scope all personal business keys to user_id. No user column on shared catalogue rows.

Use text with CHECK membership for the closed sets below. Reject blank required strings. Convert whitespace-only optional strings to null except language tags, which reject blanks. Dates represent calendar days. Amounts are finite nonnegative `numeric(16,4)`. Currency is `text` matching three uppercase ASCII letters, required for any amount. Zero means free, null means unknown. Validate currency against supported ISO 4217 codes before settlement. No implicit currency conversion.

Source references on holdings and entitlements retain uniqueness across tombstones to prevent repeat claims. Other business uniqueness below applies to live rows via partial unique indexes where deleted_at is null. Primary and FK target keys are unconditional. A restore must recheck uniqueness. Use RESTRICT on physical deletion throughout, including account references. Retire catalogue entries by lifecycle state. Soft deletion is for corrections or user removal. Refuse to retire a parent with live dependants by deletion unless a single transaction reassigns or tombstones them. Validate live parents under lock on writes. Never cascade a catalogue edit into personal history. Account erasure requires a privileged, audited child-first purge and sync invalidation before removing the identity.

## Shared catalogue

| Table and meaning | Columns beyond common fields | Additional constraints |
| --- | --- | --- |
| publishers · imprint or publishing organisation | name text, website text? | Names may collide |
| game_systems · rules family | name text | Review similar names without blocking distinct systems |
| game_editions · rules edition | system_id uuid → game_systems, name text | Unique system_id + name |
| product_ranges · editorial line | name text, publisher_id uuid? → publishers | No required edition or publisher |
| product_types · extensible classification | code text, label text | Unique code. Add rows for adventures, maps, dice, fanzines or other classes |
| products · underlying work | title text, subtitle text?, description text?, type_id uuid? → product_types | Titles may repeat. One optional primary type |
| product_publishers · co-publication | product_id uuid → products, publisher_id uuid → publishers | Unique pair |
| product_editions · rules compatibility | product_id uuid → products, edition_id uuid → game_editions | Unique pair |
| range_memberships · membership | product_id uuid → products, range_id uuid → product_ranges | Unique pair |
| variant_categories · reusable preference vocabulary | code text, label text | Unique code, e.g. sketch, collector, leatherette |
| variants · publisher wording, even for a proposed version | product_id uuid → products, label text, category_id uuid? → variant_categories | Unique product_id + label. Preserve original spelling |
| formats · presentation | code text, label text, medium text | Unique code. medium in physical, digital. Hardback and hardcover can use one code |
| releases · concrete announced or published issue | variant_id uuid → variants, format_id uuid → formats, issue_key text, language_tag text?, published_on date?, availability text, source text?, confirmed_on date?, notes text? | Unique variant_id + format_id + issue_key. Allowed availability announced, crowdfunding, preorder, current, out_of_print, discontinued, cancelled, unknown |
| variant_intentions · current evidence about a prospective version | variant_id uuid → variants, state text, source text?, confirmed_on date?, notes text? | Unique variant_id. State unknown, announced, not_planned, confirmed_absent, cancelled |
| release_identifiers · printed or external lookup key | release_id uuid → releases, kind text, raw_value text, lookup_value text, issuer text? | Unique release_id + kind + lookup_value + coalesced issuer. Never unique across releases |
| release_images · ordered cover or detail reference | release_id uuid → releases, object_path text, alt_text text, position integer | Unique release_id + position, position ≥ 0. First image is primary |
| product_links · directed relationship | from_id uuid → products, to_id uuid → products, kind text, notes text? | Different endpoints, unique from_id + to_id + kind. Types includes_product, overlaps_content, requires, replaces, related |

A product can have zero or many publishers, editions, ranges and variants. Editions and ranges are independent. Releases inherit the product through their variant. Use a per-title default variant labelled Standard when supported by evidence. For an unknown designation use an explicitly unclassified label with no category. Avoid inventing a format for a rumour. The issue key is a stable editorial discriminator for reprints or territories, e.g. first-uk. Exclude mutable price, date and barcode from identity. A second format can reuse a variant. Once assigned, the issue key is immutable. Do not derive it from the current language spelling, identifier, title, price or publication date.

### Release identity

| Change | Editorial treatment |
| --- | --- |
| Identical printing or minor typo fixes | Reuse the release and its goal slot. Record another copy only if acquired. |
| Replacement ISBN alone | May reuse the release after checking presentation and contents. Keep both searchable identifier rows, including obsolete codes. |
| Distinct cover sold as a variant | Separate variant and release. |
| Another language, physical format or substantial revision | Separate release. Reuse the variant when its designation is unchanged. Give distinct issues of the same format and variant distinct stable keys. |
| New game edition | Normally create a new product. Review cross-compatible works individually. |

Use a nullable, structurally checked [BCP 47](https://www.rfc-editor.org/rfc/rfc5646) tag such as `fr-CA`. Reject blanks. Trim surrounding spaces and store lowercase. The structural subset accepts primary language, optional extlang, script, region, variants, extensions and private-use forms. It does not validate IANA registrations, grandfathered forms, repeated subtags or semantic aliases. Correct the tag in place when metadata is wrong. Null means unknown, including historical material. Never default to English. Correcting catalogue metadata does not change identity. Language is a release attribute, not a slot dimension. A future ordered language preference could rank matching releases and flag unknowns for confirmation without adding mandatory copies.

Crowdfunding and preorder represent availability before publication. Neither grants a personal commitment or counts as publication by itself. Only use published_on for actual dates through today. An issue once current, out of print or discontinued stays in that published group. A recorded date cannot be cleared. Even archived publication evidence blocks confirmed absence.

Record intention without any release. Missing evidence reads as unknown. A concrete announcement can create a release when the variant and format are identified. An announcement alone cannot establish ownership. Reject confirmed absence of an ever-produced variant if published evidence exists for that exact title and variant. Resolve contradictory reports by editorial review, retaining historical releases. Cancellation of a plan does not withdraw prior issues. Preserve the source and date when revising a decision. For later printings needing independent plans, revisit intention granularity.

Identifiers are optional and many per release. Keep leading zeros. Keep raw_value unchanged. Match the stored lookup_value contract on queries. Trim and lowercase kind and issuer. For isbn strip hyphens and whitespace, uppercase X and accept 10 or 13 character shapes without checksum validation. For barcode strip whitespace and require digits. For publisher and other external kinds trim outer spaces only and preserve case. Use issuer for code namespaces. Null issuers compare equal within a release. Add historical codes as additional rows. Search compatible kinds and return distinct live release IDs including historical candidates. Show title, cover, publisher, variant, issue, format and availability to disambiguate. Never auto-select the first result.

## Personal records

| Table and meaning | Columns beyond common and owner fields | Additional constraints |
| --- | --- | --- |
| purchases · one transaction | retailer text?, purchased_on date?, currency text?, total numeric(16,4)?, method text?, notes text? | Validate amount and currency |
| refunds · one payment returned | purchase_id uuid → purchases, refunded_on date, amount numeric(16,4), notes text? | Positive finite amount in original transaction currency. Multiple rows per purchase, including same day and amount |
| purchase_items · one unit or reward | purchase_id uuid → purchases, product_id uuid? → products, release_id uuid? → releases, price numeric(16,4)?, method text?, notes text? | Exactly one catalogue target. Price uses parent currency |
| holdings · one promised or received copy | release_id uuid → releases, item_id uuid? → purchase_items, entitlement_id uuid? → entitlements, state text, received_on date?, state_changed_on date?, state_reason text?, location text?, notes text? | State pledged, ordered, awaiting_release, owned, cancelled, returned, sold, gifted, lost, disposed. Unique non-null item_id and unique non-null entitlement_id separately. At most one source |
| entitlements · one right to a digital copy | release_id uuid → releases, item_id uuid? → purchase_items, state text, library text?, notes text? | Digital only. Unique non-null item_id. State awaiting_release, awaiting_claim, fulfilled, revoked |
| preferences · explicit purchase decision | product_id uuid? → products, release_id uuid? → releases, medium text?, intent text, notes text? | Exactly one target. medium null, physical or digital, null for release. Unique release or product + coalesced medium. Intent needed, wanted, interested, not_interested, unclassified |
| goals · collecting policy | edition_id uuid? → game_editions, range_id uuid? → product_ranges, scope text, activity text, medium_rule text, strategy text, priority integer | Exactly one target. Unique owner + priority, priority ≥ 0. Values below |
| goal_titles · selected work | goal_id uuid → goals, product_id uuid → products | Unique goal_id + product_id. Must belong to target |
| goal_variants · ranked choices | goal_id uuid → goals, category_id uuid? → variant_categories, variant_id uuid? → variants, rank integer, role text, fallback text? | Exactly one selector. Unique goal + rank and goal + each non-null selector. Positive rank. Rules below |
| discoveries · unresolved observation or later match | photo_path text?, provisional_title text?, notes text?, observed_price numeric(16,4)?, currency text?, retailer_or_event text?, discovered_on date?, barcode text?, product_id uuid? → products | Require at least one of photo, title, notes, barcode or product. Non-unique barcode. Validate money |

Goal scope is `all_titles`, `all_physical_titles`, `all_digital_titles`, `all_variants` or `selected_titles`. Activity is `active`, `paused`, `stopped`, `not_interested` or `unclassified`. Medium rule is `physical_only`, `digital_only`, `either`, `both` or `physical_with_complimentary`. Physical scope permits physical_only or physical_with_complimentary, digital scope permits digital_only. Other scopes use any rule. Strategy is `any`, `preferred` or `exclusive`. For all_variants require any, avoiding contradictory exclusions.

Choice role is preferred or alternative. Fallback is null for preferred and required for alternatives, one of always, confirmed_absent, confirmed_absent_or_cancelled. Exclusive allows preferred choices only. Preferred and exclusive need at least one preferred row. Any uses no choices. Lower rank wins within a role. An exact variant is title-local. Selected goals require one or more goal_titles, other scopes have none. The goal operation validates the final batch. Direct writes are denied. An editorial membership change that would invalidate selected titles or exact choices is rejected.

### Money, copies and delivery

One purchase has zero to many lines while being recorded. Use one line per unit, including multiple identical copies. An unresolved product-level line can be refined to a release. A line with a known title must resolve only within that title. Match linked releases exactly when specified. Require a digital release for an entitlement. For a line choose one direct holding or one entitlement, never both, including across tombstones. A fulfilled right has exactly one linked holding of the same release and owner, initially owned. Later disposal preserves the link and cannot reopen the claim. Create it atomically on claim. Lock the source line or right to prevent concurrent double claims. Revoke an unfulfilled right without granting a copy. An owned copy may exist with no receipt. Allow received_on for owned, returned, sold, gifted, lost and disposed only. Preserve it on exit, even if null because the original date is unknown. Never set it for pending or cancelled commitments. When both dates exist require state_changed_on ≥ received_on. Record the latest optional transition date and reason independently of server write time.

### History and refunds

A commitment may become owned on receipt or cancelled before receipt. A received copy can become returned, sold, gifted, lost or disposed. Only owned counts now. Retain the original holding ID, receipt date, source, last known location, purchase lines and prices. A reacquisition is a new holding. These transitions never set deleted_at. One current state cannot reconstruct earlier transitions, repeated losses or historical snapshots. See [lifecycles](diagrams/acquisition-lifecycle.md).

Add one refund row per actual repayment, even for cancelled pledges. A scalar on purchases would overwrite partial refunds. Enforce (user_id,purchase_id) → purchases(user_id,id) and owner RLS. Index (user_id,purchase_id,refunded_on). Reuse the refund UUID on retries. Do not infer repayments from returns or edit original amounts. Serialize owner writes and check cumulative refunds on every change to payments or lines. Require an original currency and preserve it once money is recorded. Reject refunds above known original expenditure. If gross is unknown, show refunded amount separately and defer net and full/partial classification until gross is known. Revalidate when completed. A known live line subtotal cannot become unknown while its recorded refunds remain live. Recorded purchase currency and non-null total are immutable.

Gross uses the original transaction rule below. Sum live repayments once per purchase before joining any lines. Net = gross − refunds. A positive refund less than gross is partial, equality with positive gross is full. Neither affects ownership. No tax ledger, currency conversion, resale revenue or allocation to lines is proposed.

### Digital locations and cost

Use location for a shelf or digital library reference, never PDF bytes or credentials.

Method is optional text at transaction and line level. A line overrides its parent. Suggested codes include retail, standalone_pdf, complimentary, discounted_bundle, bits_and_mortar, crowdfunding, gift, second_hand and free_download. A complimentary physical-book PDF is a separate zero-price digital line with a right or direct digital holding. Multiple rewards share one pledge transaction. Never infer a PDF from the book. An outstanding right can point to DriveThruRPG, a publisher account or a crowdfunding service. A downloaded copy may instead reference local storage.

Count a known transaction total once, even if item allocations differ due to tax, postage or discount. Otherwise sum lines only when every price is known and there is at least one line. Show incomplete subtotals separately. Group by currency. Never add a total to its lines or repeat it through a join to copies. Example — a £40 book with a complimentary PDF totals £40. A £45 bundle allocated £35 and £10 totals £45. Flag discrepancies for review without rewriting a receipt.

A discovery is private before and after resolution. Link it to the chosen product only after confirmation. If absent from the catalogue, retain the observation until an authorised editor creates that product. Preserve the original photo and observed price. Linking confers neither ownership nor publication rights.

### Containment

Use includes_product for an actual component with a catalogue identity, overlaps_content for shared material and related for association alone. Record unlisted components descriptively until modelled. No link creates a holding, right, completion credit or allocated cost. An owned Dragonbane box can supply equivalent content without granting the separately published hardcover. Future release-level links could specify component issue, quantity and evidence for an informational “available in box” label. Ownership propagation remains out of scope.

### Index plan

Use B-tree PKs, parent keys and the scoped partial unique keys above. Index each referencing FK unless already a leading prefix, including reverse membership lookups and the target of product_links. Use owner first for private lookups and composite references. Add live indexes on release_identifiers(lookup_value,kind,release_id), products(lower(title)), variants(product_id,category_id), holdings(user_id,release_id,state), entitlements(user_id,release_id,state), purchases(user_id,purchased_on,id) and discoveries(user_id,discovered_on,id). Index unresolved discoveries by owner and barcode when present. Owner-filtered tombstone recovery and change-feed indexes are deferred to Step 9. Measure plans before adding fuzzy search, extra status indexes or denormalised counts.

## Relationship diagram

The [shared catalogue](diagrams/catalogue-model.md) and [personal records](diagrams/personal-data-model.md) diagrams together cover the schema. Optional endpoints follow the exclusive choices specified above.
