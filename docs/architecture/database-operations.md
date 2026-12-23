# Database operations and verification

The [schema](database.md), grants, RLS, authorised operations and database tests run locally. Neither client is connected. Storage and offline transport are future work.

## Access boundary

Enable [Row-Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security) in the same migration that creates each table. Revoke implicit access and grant operations explicitly. The local configuration switches off automatic exposure of new public relations. Require policies and grants together, even for the first collector.

| Principal | Shared catalogue | Personal rows | Objects (future) |
| --- | --- | --- | --- |
| Anonymous or expired session | None | None | None |
| Authenticated collector | SELECT live rows only | Own live rows only, writes through owner-checked operations | Read authorised covers and own private discovery photos |
| Restricted hoard_editor | Catalogue reads including tombstones and restricted writes | No additional rights | Manage catalogue images only |
| Trusted maintenance backend | Restricted maintenance tasks | Explicitly authorised maintenance only | Explicit lifecycle tasks |

For a personal table require `user_id = (select auth.uid())` on the existing row via USING and on its replacement via WITH CHECK. Insert checks must validate owner and parents. Reject owner changes, backdated versions, guessed foreign IDs and cross-user reparenting. Use immutable ownership plus composite FKs even where a child has just one parent. Deny hard deletes and arbitrary timestamp edits. Route writes through narrowly granted operations that compare expected versions and apply dependent checks atomically. Prefer security-invoker views. Where tombstoning or audit writes require elevation, use a fixed empty search_path, fully qualified names, explicit caller checks and a dedicated least-privileged role. Revoke PUBLIC execution. Never trust editable profile metadata for editor membership.

Keep deletion notices available to authorised sync readers after live rows disappear. Protect feed, receipts and any exports to the same scope as the underlying rows. Exclude personal data from catalogue projections, usage counts and diagnostic logs. Avoid revealing existence through constraint errors. Never use a privileged test session to demonstrate collector access.

Use separate private [Storage buckets and object policies](https://supabase.com/docs/guides/storage/security/access-control) for curated images and personal photographs. Validate bucket, authenticated owner and first path segment on insert, read, rename, replace and delete. Use owner UUID / discovery UUID / random object ID. Restrict type and size, strip photo metadata, reject PDFs and use short-lived authorised downloads. Delete orphans after a grace period. Personal photos never become public by resolving a discovery.

Only public client configuration may enter an app bundle. Service-role and secret keys can bypass RLS. Keep them in a server secret manager, out of Git, client environment variables, CI output and logs. Rotate after exposure. Do not copy local CLI status output into issues.

## Implemented migrations and operations

Apply [the migrations](../../supabase/migrations) in filename order. Foundations creates roles, the private schema, caller resolution and server metadata. Catalogue and personal migrations create each table with its constraints, indexes, RLS and grants in the same migration. Integrity installs transition guards and final-state validation. Operations builds and grants the following fixed functions. No seed classifications are necessary to install. Do not preload commercial titles.

| Function in public | Allowed caller | Ordered sections |
| --- | --- | --- |
| record_acquisitions | authenticated | purchases, purchase_items, refunds, entitlements, holdings |
| configure_goals | authenticated | goals, goal_titles, goal_variants |
| save_preferences | authenticated | preferences |
| save_discoveries | authenticated | discoveries |
| edit_catalogue | explicitly assumed hoard_editor role | 17 shared tables in schema order |

All five are SECURITY DEFINER with an empty search path. Owner hoard_writer cannot log in or bypass RLS. It has SELECT, INSERT and UPDATE grants only on the application tables. The operations migration generates static SQL from fixed sections and snapshots their allowed columns at install time. There is no runtime SQL construction. Later column changes require deliberate operation review. PUBLIC, anonymous and service-role execution are revoked. No role membership is inferred from profile metadata. Only trusted maintenance may provision editor membership. There is no admin UI or editor audit log yet.

Collectors SELECT live catalogue rows and live personal rows scoped to auth.uid(). No client has table DML. The private SQL caller helper resolves auth.uid() at definition time. The writer's personal policies require this same owner on reads and writes, including WITH CHECK. An editor operation can internally validate dependencies across owners but cannot write personal rows or return them. Its response contains only changed catalogue IDs and versions. Failure messages combine inaccessible, stale and invalid changes. The editor role itself has no personal SELECT. The definer functions check identity or explicit role before acquiring locks. The internal stamp, catalogue_guard, history_guard and validate_graph functions run with invoker privileges. Private functions are unavailable to clients. Never allow untrusted direct SQL sessions to set JWT claims. A trusted gateway must verify tokens.

### Batch contract

Pass one JSON object named batch. Each section contains an array of entries. Supply a stable UUID. Creation omits expected_version. For update, delete or restore include action and the current positive expected_version. Values are a patch for updates. Delete and restore accept no values. Never supply metadata, user_id or computed lookup_value. Success returns an array of section, id and accepted version, including tombstone versions needed for restoration. Normal reads omit tombstones. A lost deletion receipt currently needs trusted recovery. A stale request fails the entire call. Never reuse IDs for reacquisition.

Example of fulfilling a pending entitlement through record_acquisitions. Replace all sample UUIDs and the version with values from the caller's own records.

```json
{
  "entitlements": [{
    "id": "10000000-0000-4000-8000-000000000001",
    "action": "update", "expected_version": 1,
    "values": {"state": "fulfilled"}
  }],
  "holdings": [{
    "id": "10000000-0000-4000-8000-000000000002",
    "values": {
      "entitlement_id": "10000000-0000-4000-8000-000000000001",
      "release_id": "10000000-0000-4000-8000-000000000003",
      "state": "owned"
    }
  }]
}
```

Submit a purchase with its lines and deliveries in one batch. Resolve a provisional line by clearing product_id and setting release_id to an issue of the same title. A refund references its original purchase. For state changes patch the copy state and optional dates and reason. Initial historical rows may start in an exit state. Subsequent transitions follow the [state diagrams](diagrams/acquisition-lifecycle.md). A pending claim must deliver an owned copy. Fulfilled rights and their copies must be archived or restored together. A fulfilled claim remains linked after disposal.

Goal membership and choice requirements are checked on the final graph. Immediate foreign keys require parents first, handled by section order. Immediate unique indexes require freeing a key before reuse. To swap priorities or ranks use an unused temporary rank and the next expected version for the second update in the same array. A selected title that would lose its last valid membership blocks the catalogue change. Resolve dependants explicitly.

### Concurrency and deletion

Use READ COMMITTED. Collector operations take a shared transaction advisory lock on the catalogue boundary and an exclusive key derived from the owner. An editor holds the exclusive catalogue boundary. These locks precede validation reads and release at transaction end. Key collisions only serialize unrelated writers. Validate the live graph once per batch, including all affected owner totals, even for restores. At personal scale this simplifies write races. Profile large catalogues before scaling. Trusted maintenance must use these operations for normal changes. Direct administrator SQL can bypass operation-only invariants.

Soft deletion increments version and sets server time. Active children block deletion and archived parents block restoration. Hard deletion is unavailable through these operations. Before account erasure, coordinate a privileged purge of private children before parents, remove private objects and invalidate device snapshots. Even archived rows retain restrictive FKs. No account-erasure orchestration, mutation receipts, tombstone feed or automatic purge exists.

## Future offline protocol

Step 2C is limited to stable IDs, server-controlled timestamps, record versions, deletion handling and ownership boundaries. The following is a Step 9 proposal. SQLite, change journal, mutation receipts, transport and conflict resolution are deferred together. See [offline sequences](diagrams/offline-synchronisation.md).

1. Store catalogue and owner-scoped snapshots separately. Keep IDs as UUID strings, calendar dates as dates, amounts as decimal strings or scaled integers and timestamps in UTC. Keep generated database types at an adapter boundary. Partition queues, cursors and photos per identity and clear or securely isolate on sign-out.
2. Generate entity and mutation UUIDs before writing. Apply a local change and enqueue its payload, expected version and dependencies in one SQLite transaction. Submit parents first or submit an atomic graph. Send the same mutation ID on retries. Never trust device clocks for ordering.
3. In one server transaction validate identity, lock the owner's idempotency receipt key, reject reuse with a different payload and return the prior result for a matching retry. An insert must also honour entity and business keys. A second distinct copy gets a separate UUID. Enforce uniqueness for coexisting receipt claims. Never deduplicate solely on title or barcode.
4. Compare expected version under lock. On mismatch return the current authorised record or tombstone for explicit resolution. Preserve the local draft. Do not silently overwrite another device's price, ownership or preference. A stale edit cannot resurrect a deletion. Resolve duplicate catalogue submissions through editorial review.
5. Proposed infrastructure for later review — transactional change journal with one ordered cursor per catalogue or owner stream. Serialize cursor assignment by locking the stream counter until commit. Acquire multiple counters in stable order. Store stream, position, entity kind, UUID, version, operation and safe payload or tombstone in the same transaction. Unique (stream, position) supports paging. A plain sequence allocated before commit can miss a late commit. Timestamps alone can tie. Assess contention before scaling.
6. Bootstrap with a consistent snapshot and its watermarks. Pull catalogue before dependent personal references. Include referenced historical releases. Return transaction-complete batches, deferring unresolved references. Apply changes and advance the cursor in a single local transaction. Ignore already-applied versions. A crash before acknowledgement safely replays a batch. Refresh on reconnect and show last successful sync.
7. Review retention in Step 9 based on actual data volumes and device absences. Assume small personal datasets. No time-based pruning is approved. On an unusable cursor, scope change, incompatible schema or corruption, stage a fresh snapshot, validate references, then atomically swap it in. Preserve queued drafts and reconcile them against accepted IDs and versions before resubmission. Never blindly repeat expired financial operations. Purges invalidate old cursors. No retention interval has been approved.

## Migration and CI tests

See [local commands](../../supabase/README.md). The separate database job starts a disposable local stack, verifies migration history and loopback publication, runs pgTAP with synthetic role fixtures, checks for rollback and runs four independent-session races. It checks schema dumps before and after testing. The optional repeat mode compares separate installations. No hosted project, production credentials or application dependencies are involved.

The security suite exercises anonymous and two authenticated identities, direct DML denial, ownership reassignment, all composite parent references, restricted operations and final state. The editor creates synthetic catalogue data through its RPC. Setup and introspection use trusted SQL. The concurrency harness verifies blocking through pg_blocking_pids, commits the first writer and requires the second to fail with the expected application error. It then checks the resulting rows for fulfilment, over-refunds, version races and parent deletion.

Future migrations must extend the expected history, schema assertions and regression fixtures. Exercise upgrade paths with disposable prior-version data. Object-policy tests await Storage enablement. Step 9 must test replay receipts, interrupted batches and snapshot recovery. Neither is covered by current database tests.
