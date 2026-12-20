# Database operations and verification

Proposed controls for [the schema](database.md). Only local environment smoke testing is implemented. No app connects to this database.

## Access boundary

Enable [Row-Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security) in the same migration that creates each table. Revoke implicit access and grant operations explicitly. The local configuration switches off automatic exposure of new public relations. Require policies and grants together, even for the first collector.

| Principal | Shared catalogue | Personal rows | Objects |
| --- | --- | --- | --- |
| Anonymous or expired session | None initially | None | None |
| Authenticated collector | SELECT live rows only | Own live rows only, writes through owner-checked operations | Read authorised covers and own private discovery photos |
| Future catalogue editor | Audited catalogue writes via restricted operations | No additional rights | Manage catalogue images only |
| Trusted maintenance backend | Restricted maintenance tasks | Explicitly authorised maintenance only | Explicit lifecycle tasks |

For a personal table require `user_id = (select auth.uid())` on the existing row via USING and on its replacement via WITH CHECK. Insert checks must validate owner and parents. Reject owner changes, backdated versions, guessed foreign IDs and cross-user reparenting. Use immutable ownership plus composite FKs even where a child has just one parent. Deny hard deletes and arbitrary timestamp edits. Route writes through narrowly granted operations that compare expected versions and apply dependent checks atomically. Prefer security-invoker views. Where tombstoning or audit writes require elevation, use a fixed empty search_path, fully qualified names, explicit caller checks and a dedicated least-privileged role. Revoke PUBLIC execution. Never trust editable profile metadata for editor membership.

Keep deletion notices available to authorised sync readers after live rows disappear. Protect feed, receipts and any exports to the same scope as the underlying rows. Exclude personal data from catalogue projections, usage counts and diagnostic logs. Avoid revealing existence through constraint errors. Never use a privileged test session to demonstrate collector access.

Use separate private [Storage buckets and object policies](https://supabase.com/docs/guides/storage/security/access-control) for curated images and personal photographs. Validate bucket, authenticated owner and first path segment on insert, read, rename, replace and delete. Use owner UUID / discovery UUID / random object ID. Restrict type and size, strip photo metadata, reject PDFs and use short-lived authorised downloads. Delete orphans after a grace period. Personal photos never become public by resolving a discovery.

Only public client configuration may enter an app bundle. Service-role and secret keys can bypass RLS. Keep them in a server secret manager, out of Git, client environment variables, CI output and logs. Rotate after exposure. Do not copy local CLI status output into issues.

## Future offline protocol

Step 2C is limited to stable IDs, server-controlled timestamps, record versions, deletion handling and ownership boundaries. The following is a Step 9 proposal. SQLite, change journal, mutation receipts, transport and conflict resolution are deferred together. See [offline sequences](diagrams/offline-synchronisation.md).

1. Store catalogue and owner-scoped snapshots separately. Keep IDs as UUID strings, calendar dates as dates, amounts as decimal strings or scaled integers and timestamps in UTC. Keep generated database types at an adapter boundary. Partition queues, cursors and photos per identity and clear or securely isolate on sign-out.
2. Generate entity and mutation UUIDs before writing. Apply a local change and enqueue its payload, expected version and dependencies in one SQLite transaction. Submit parents first or submit an atomic graph. Send the same mutation ID on retries. Never trust device clocks for ordering.
3. In one server transaction validate identity, lock the owner's idempotency receipt key, reject reuse with a different payload and return the prior result for a matching retry. An insert must also honour entity and business keys. A second distinct copy gets a separate UUID. Enforce uniqueness for coexisting receipt claims. Never deduplicate solely on title or barcode.
4. Compare expected version under lock. On mismatch return the current authorised record or tombstone for explicit resolution. Preserve the local draft. Do not silently overwrite another device's price, ownership or preference. A stale edit cannot resurrect a deletion. Resolve duplicate catalogue submissions through editorial review.
5. Proposed infrastructure for later review — transactional change journal with one ordered cursor per catalogue or owner stream. Serialize cursor assignment by locking the stream counter until commit. Acquire multiple counters in stable order. Store stream, position, entity kind, UUID, version, operation and safe payload or tombstone in the same transaction. Unique (stream, position) supports paging. A plain sequence allocated before commit can miss a late commit. Timestamps alone can tie. Assess contention before scaling.
6. Bootstrap with a consistent snapshot and its watermarks. Pull catalogue before dependent personal references. Include referenced historical releases. Return transaction-complete batches, deferring unresolved references. Apply changes and advance the cursor in a single local transaction. Ignore already-applied versions. A crash before acknowledgement safely replays a batch. Refresh on reconnect and show last successful sync.
7. Review retention in Step 9 based on actual data volumes and device absences. Assume small personal datasets. No time-based pruning is approved. On an unusable cursor, scope change, incompatible schema or corruption, stage a fresh snapshot, validate references, then atomically swap it in. Preserve queued drafts and reconcile them against accepted IDs and versions before resubmission. Never blindly repeat expired financial operations. Purges invalidate old cursors. No retention interval has been approved.

## Future migration test plan

After schema approval, version migrations and transactional pgTAP files together. Test release identity across ISBN changes and translations, retained receipt dates, exclusion of former copies and multiple refunds independent of returns. Test a clean local rebuild and an upgrade from the previous fixture set on a disposable local stack. Never reset a working collector database. Seed deterministic synthetic publishers, two collectors A and B, an editor and overlapping catalogue examples. Each test plans assertions, finishes and rolls back. Use [Supabase database testing](https://supabase.com/docs/guides/database/testing) with `sh supabase/local.sh test`. Fail on assertion errors, skipped prerequisites or plan mismatch.

| Test family | Expected evidence |
| --- | --- |
| Schema and integrity | Inspect types, nullability, PKs, FK directions, indexes and policies. Reject orphan issues, duplicate memberships, self-links, invalid targets, bad ranks and incompatible medium choices. Allow a barcode on two releases and a title with no barcode. |
| Permissions | Create fixtures as setup role, then SET LOCAL ROLE authenticated and set request claims separately for A and B. Assert visible IDs. Try SELECT, INSERT, UPDATE, DELETE, owner reassignment, forged parent IDs and direct function calls on every private table. Expect no foreign rows or side effects. Repeat as anonymous and with absent claims. |
| Catalogue and Storage | Collectors can read live titles but cannot publish, retire or upload covers. Verify editor limits and absence of private access. Use local API tests for object paths, signed URL expiry and user-to-user photo access when Storage is enabled. |
| Ownership and goals | Allow two intentional copies. Reject physical entitlements, duplicate fulfilment, mismatched releases and unpaid automatic grants. Replay the four acceptance cases in domain tests. Verify stored inputs with pgTAP. |
| Transactions | Validate currency, free and missing prices, multiple rewards, title-to-release refinement, exclusive source links, parent currency changes and rollback on invalid lines. Ensure one total after joining multiple copies. |
| Sync prerequisites | Check server timestamps, monotone versions, retry identity, delete visibility, stale edits, interrupted batches and full recovery. Use two independent database sessions for concurrent fulfilment and delayed commits. Test isolation of both feeds and receipts. |

### Database CI in Step 2C

Introduce a separate Linux job on a disposable runner. Start a fresh local Supabase stack, apply the version-controlled migrations in order and run pgTAP against that instance. Include schema constraints, ownership checks, cross-user read and write isolation and catalogue permissions. Fail the job on migration errors, missing test suites or failed assertions. Stop and discard only the disposable CI environment on every exit. Use synthetic identities and local credentials without a remote link or production secrets. Keep ordinary application checks independent of Docker. The current workflow still runs only application checks.
