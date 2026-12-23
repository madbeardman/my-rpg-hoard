# 003 · Catalogue, ownership and offline boundaries

**Accepted in Step 2B.1 at architecture level.** [Schema details](../architecture/database.md) are implemented by five local Step 2C migrations.

## Accepted

- Share the catalogue across collectors. Keep product, variant, format and release distinct. Extensible classifications and optional normalised variant categories support filtering while preserving publisher wording. Publication evidence is title-specific. A confirmed absence creates no release.
- Preserve stable issue keys and historical identifiers. Identical reprints, typo fixes and an ISBN change alone need no new issue. Distinct covers, languages, formats and substantial revisions require separate releases. A new game edition normally merits a new product. Optional BCP 47 tags represent known languages. Reprints and translations do not multiply ordinary goal slots.
- Keep user decisions separate from ownership, commitments and digital rights. Allow multiple copies and independent physical and digital requirements. Resolve intent by release, product plus medium, product, highest-priority applicable goal, then unclassified. Wanted does not authorise substitution. See [collection rules](../architecture/collection-rules.md).
- Keep a current lifecycle state per copy, original receipt and purchase evidence, and optional latest transition date and reason. Only owned fulfils a slot. Former copies remain searchable. A cancellation is not previous ownership. A full event log is unnecessary.
- Preserve multi-item transaction totals. Record each repayment independently in the original currency. Partial and full refunds change net expenditure only. The 27th table, refunds, supports multiple dated repayments without overwriting earlier ones.
- Distinguish physical inclusion from overlapping or related content. Neither automatically transfers ownership or purchase cost to a separate release.
- Require authenticated catalogue reads, restricted administration, composite owner references and RLS from the first application migration. Keep photographs private and credentials out of clients.
- Step 2C covers stable IDs, server timestamps, versions, deletion handling, owner boundaries and disposable database CI. Docker supports local database testing only. Application development, builds and production do not depend on Docker Desktop.
- Offline-first mobile design must preserve unsent drafts during recovery. SQLite, the change journal, mutation receipts and conflict resolution belong to Step 9.

## Step 2C implementation

Use five fixed batch operations owned by a non-login role with explicit grants and RLS. This allows complete purchases, paired claims and multi-row goals to be checked together. A separate editor role avoids adding a membership table. No client inherits it. Catalogue edits take an exclusive transaction advisory lock. Collector writes share that boundary and serialize per owner. This deliberately favours correctness at personal scale over high write throughput. Reassess lock contention and whole-graph checks with representative volumes.

Reserve acquisition source links across tombstones to prevent replay. Preserve original totals and currency. Unknown expenditure can retain refund evidence without a guessed net. No reference rows are required to install. Synthetic fixtures are test-only.

## Deferred or proposed details

Review retention in Step 9 with actual usage. No arbitrary expiry or short purge window is authorised. The journal ordering mechanism remains a proposal. Language ranking, release-level component quantities, richer evidence history and any future ownership propagation require separate review. Refund limits are implemented for known expenditure. No general ledger, public contribution workflow or new hosting integration is approved here.
