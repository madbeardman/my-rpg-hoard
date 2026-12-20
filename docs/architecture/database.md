# Database specification · Step 2B

**Proposed for review.** PostgreSQL 17 is the authority. SQLite will eventually cache the collector's working set. No application relations, policies, functions or migrations exist yet.

[Relationship diagram](#relationship-diagram) · [Collection rules](collection-rules.md) · [Security, sync and tests](database-operations.md) · [Decisions](../decisions/003-database.md)

## Reading the schema

Names in the tables below are proposed SQL identifiers. Columns are required unless followed by `?`. An arrow declares a foreign key to the target's id. Each reference is many-to-one unless a unique key narrows it. All tables, including links, have these additional columns.

| Column | PostgreSQL type | Contract |
| --- | --- | --- |
| id | uuid | Primary key, supplied by writer as random UUID v4 before first save |
| created_at | timestamptz | Server time on insert, immutable |
| updated_at | timestamptz | Server time on every accepted write |
| version | bigint | Starts at 1, positive, incremented by server on change |
| deleted_at | timestamptz? | Null while live, set only through authorised delete operation |

All personal tables additionally require `user_id uuid → auth.users`, immutable and assigned from the authenticated identity. Give each personal parent a unique key on `(user_id,id)`. Every personal-to-personal arrow is a composite FK using the same user_id. Scope all personal business keys to user_id. No user column on shared catalogue rows.

Use text with CHECK membership for the closed sets below. Reject blank required strings and trim optional strings to null. Dates represent calendar days. Amounts are finite nonnegative `numeric(16,4)`. Currency is `text` matching three uppercase ASCII letters, required for any amount. Zero means free, null means unknown. Validate currency against supported ISO 4217 codes before settlement. No implicit currency conversion.

Business uniqueness below applies to live rows via partial unique indexes where deleted_at is null. Primary and FK target keys are unconditional. A restore must recheck uniqueness. Use RESTRICT on physical deletion throughout, including account references. Retire catalogue entries by lifecycle state. Soft deletion is for corrections or user removal. Refuse to retire a parent with live dependants by deletion unless a single transaction reassigns or tombstones them. Validate live parents under lock on writes. Never cascade a catalogue edit into personal history. Account erasure requires a privileged, audited child-first purge and sync invalidation before removing the identity.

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
| releases · concrete announced or published issue | variant_id uuid → variants, format_id uuid → formats, issue_key text, published_on date?, availability text, source text?, confirmed_on date?, notes text? | Unique variant_id + format_id + issue_key. Allowed availability announced, current, out_of_print, discontinued, cancelled, unknown |
| variant_intentions · current evidence about a prospective version | variant_id uuid → variants, state text, source text?, confirmed_on date?, notes text? | Unique variant_id. State unknown, announced, not_planned, confirmed_absent, cancelled |
| release_identifiers · printed or external lookup key | release_id uuid → releases, kind text, raw_value text, lookup_value text, issuer text? | Unique release_id + kind + lookup_value + coalesced issuer. Never unique across releases |
| release_images · ordered cover or detail reference | release_id uuid → releases, object_path text, alt_text text, position integer | Unique release_id + position, position ≥ 0. First image is primary |
| product_links · directed relationship | from_id uuid → products, to_id uuid → products, kind text, notes text? | Different endpoints, unique from_id + to_id + kind. Types includes_product, overlaps_content, requires, replaces, related |

A product can have zero or many publishers, editions, ranges and variants. Editions and ranges are independent. Releases inherit the product through their variant. Use a per-title default variant labelled Standard when supported by evidence. For an unknown designation use an explicitly unclassified label with no category. Avoid inventing a format for a rumour. The issue key is a stable editorial discriminator for reprints or territories, e.g. first-uk. Exclude mutable price, date and barcode from identity. A second format or separate printing can reuse a variant. A different cover sold as a distinct version can have its own variant.

Record intention without any release. Missing evidence reads as unknown. A concrete announcement can create a release when the variant and format are identified. An announcement alone cannot establish ownership. Reject confirmed absence of an ever-produced variant if published evidence exists for that exact title and variant. Resolve contradictory reports by editorial review, retaining historical releases. Cancellation of a plan does not withdraw prior issues. Preserve the source and date when revising a decision. For later printings needing independent plans, revisit intention granularity.

Identifiers are optional and many per release. Keep leading zeros. Normalise ISBN separators and case, retain barcode digits as text and respect publisher code namespaces. Use a shared deterministic normaliser on ingestion and lookup. Search compatible kinds and return distinct live release IDs including historical candidates. Show title, cover, publisher, variant, issue, format and availability to disambiguate. Never auto-select the first result.

## Personal records

| Table and meaning | Columns beyond common and owner fields | Additional constraints |
| --- | --- | --- |
| purchases · one transaction | retailer text?, purchased_on date?, currency text?, total numeric(16,4)?, method text?, notes text? | Validate amount and currency |
| purchase_items · one unit or reward | purchase_id uuid → purchases, product_id uuid? → products, release_id uuid? → releases, price numeric(16,4)?, method text?, notes text? | Exactly one catalogue target. Price uses parent currency |
| holdings · one promised or received copy | release_id uuid → releases, item_id uuid? → purchase_items, entitlement_id uuid? → entitlements, state text, received_on date?, location text?, notes text? | State pledged, ordered, awaiting_release, owned. Unique non-null item_id and unique non-null entitlement_id separately. At most one source |
| entitlements · one right to a digital copy | release_id uuid → releases, item_id uuid? → purchase_items, state text, library text?, notes text? | Digital only. Unique non-null item_id. State awaiting_release, awaiting_claim, fulfilled, revoked |
| preferences · explicit purchase decision | product_id uuid? → products, release_id uuid? → releases, medium text?, intent text, notes text? | Exactly one target. medium null, physical or digital, null for release. Unique release or product + coalesced medium. Intent needed, wanted, interested, not_interested, unclassified |
| goals · collecting policy | edition_id uuid? → game_editions, range_id uuid? → product_ranges, scope text, activity text, medium_rule text, strategy text, priority integer | Exactly one target. Unique owner + priority, priority ≥ 0. Values below |
| goal_titles · selected work | goal_id uuid → goals, product_id uuid → products | Unique goal_id + product_id. Must belong to target |
| goal_variants · ranked choices | goal_id uuid → goals, category_id uuid? → variant_categories, variant_id uuid? → variants, rank integer, role text, fallback text? | Exactly one selector. Unique goal + rank and goal + each non-null selector. Positive rank. Rules below |
| discoveries · unresolved observation or later match | photo_path text?, provisional_title text?, notes text?, observed_price numeric(16,4)?, currency text?, retailer_or_event text?, discovered_on date?, barcode text?, product_id uuid? → products | Require at least one of photo, title, notes, barcode or product. Non-unique barcode. Validate money |

Goal scope is `all_titles`, `all_physical_titles`, `all_digital_titles`, `all_variants` or `selected_titles`. Activity is `active`, `paused`, `stopped`, `not_interested` or `unclassified`. Medium rule is `physical_only`, `digital_only`, `either`, `both` or `physical_with_complimentary`. Physical scope permits physical_only or physical_with_complimentary, digital scope permits digital_only. Other scopes use any rule. Strategy is `any`, `preferred` or `exclusive`. For all_variants require any, avoiding contradictory exclusions.

Choice role is preferred or alternative. Fallback is null for preferred and required for alternatives, one of always, confirmed_absent, confirmed_absent_or_cancelled. Exclusive allows preferred choices only. Preferred and exclusive need at least one preferred row. Any uses no choices. Lower rank wins within a role. An exact variant is title-local. Selected goals require one or more goal_titles, other scopes have none. Enforce parent-dependent rules at commit using deferred constraint triggers or a single write procedure with direct writes denied. Revalidate after catalogue membership changes and flag stale selections for review.

### Money, copies and delivery

One purchase has zero to many lines while being recorded. Use one line per unit, including multiple identical copies. An unresolved product-level line can be refined to a release. A line with a known title must resolve only within that title. Match linked releases exactly when specified. Require a digital release for an entitlement. For a line choose one direct holding or one entitlement, never both. A fulfilled right has exactly one linked owned holding of the same release and owner. Create it atomically on claim. Lock the source line or right to prevent concurrent double claims. Revoke an unfulfilled right without granting a copy. An owned copy may exist with no receipt. Only owned rows may have received_on. Use location for a shelf or digital library reference, never PDF bytes or credentials.

Method is optional text at transaction and line level. A line overrides its parent. Suggested codes include retail, standalone_pdf, complimentary, discounted_bundle, bits_and_mortar, crowdfunding, gift, second_hand and free_download. A complimentary physical-book PDF is a separate zero-price digital line with a right or direct digital holding. Multiple rewards share one pledge transaction. Never infer a PDF from the book. An outstanding right can point to DriveThruRPG, a publisher account or a crowdfunding service. A downloaded copy may instead reference local storage.

Count a known transaction total once, even if item allocations differ due to tax, postage or discount. Otherwise sum lines only when every price is known and there is at least one line. Show incomplete subtotals separately. Group by currency. Never add a total to its lines or repeat it through a join to copies. Example — a £40 book with a complimentary PDF totals £40. A £45 bundle allocated £35 and £10 totals £45. Flag discrepancies for review without rewriting a receipt.

A discovery is private before and after resolution. Link it to the chosen product only after confirmation. If absent from the catalogue, retain the observation until an authorised editor creates that product. Preserve the original photo and observed price. Linking confers neither ownership nor publication rights.

### Index plan

Use B-tree PKs, parent keys and the scoped partial unique keys above. Index each referencing FK unless already a leading prefix, including reverse membership lookups and the target of product_links. Use owner first for private lookups and composite references. Add live indexes on release_identifiers(lookup_value,kind,release_id), products(lower(title)), variants(product_id,category_id), holdings(user_id,release_id,state), entitlements(user_id,release_id,state), purchases(user_id,purchased_on,id) and discoveries(user_id,discovered_on,id). Index unresolved discoveries by owner and barcode when present. Support owner-filtered full recovery including tombstones. Use the change feed index described in operations for deltas. Measure plans before adding fuzzy search, extra status indexes or denormalised counts.

## Relationship diagram

Each link represents a foreign key. Optional targets on a single row obey the exclusive choices above. All nine personal relations also reference auth.users directly.

```mermaid
erDiagram
    game_systems ||--o{ game_editions : defines
    game_editions ||--o{ product_editions : supports
    products ||--o{ product_editions : matches
    publishers ||--o{ product_publishers : publishes
    products ||--o{ product_publishers : credits
    publishers |o--o{ product_ranges : labels
    product_ranges ||--o{ range_memberships : groups
    products ||--o{ range_memberships : joins
    product_types |o--o{ products : classifies
    products ||--o{ product_links : source
    products ||--o{ product_links : target
    products ||--o{ variants : defines
    variant_categories |o--o{ variants : normalises
    variants ||--o| variant_intentions : evidence
    variants ||--o{ releases : issued
    formats ||--o{ releases : presents
    releases ||--o{ release_images : depicts
    releases ||--o{ release_identifiers : indexed
    products |o--o{ discoveries : resolves
    products |o--o{ preferences : title
    releases |o--o{ preferences : issue
    game_editions |o--o{ goals : edition
    product_ranges |o--o{ goals : range
    goals ||--o{ goal_titles : selects
    products ||--o{ goal_titles : selected
    goals ||--o{ goal_variants : ranks
    variant_categories |o--o{ goal_variants : category
    variants |o--o{ goal_variants : exact
    purchases ||--o{ purchase_items : contains
    products |o--o{ purchase_items : provisional
    releases |o--o{ purchase_items : specified
    releases ||--o{ holdings : copies
    releases ||--o{ entitlements : rights
    purchase_items |o--o| holdings : direct
    purchase_items |o--o| entitlements : grants
    entitlements |o--o| holdings : fulfilled
```
