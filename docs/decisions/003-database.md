# 003 · Catalogue, copies and local database boundary

Proposed for Step 2B. Approval is pending. See the [specification and ER diagram](../architecture/database.md).

A scan must distinguish an exact issue from an acceptable substitute. Share titles and issue facts across collectors. Keep publisher terminology and optional normalisation on a variant. Let the release join it to a format only when an actual issue exists. Keep publication plans and negative evidence at title-variant scope. This avoids phantom purchases and range-wide assumptions.

Store user decisions separately from commitments, copies, rights and money. One copy per row preserves storage location and duplicate counts. A digital claim can be fulfilled exactly once. Goals derive recommendations at read time so a preference change cannot erase purchases or history.

Use a version-pinned CLI through pnpm dlx for development only. Keep the shared TypeScript domain independent of Supabase. Prove database testing locally before adding any migration or CI dependency.

## Owner decisions before migrations

| Question | Proposed default | Alternative or consequence |
| --- | --- | --- |
| What distinguishes issues? | An editorial issue key per variant and format, one primary type, one optional category. Treat Leatherette as collector only when justified for that title. | Separate territory, language and imprint fields or multiple categories if filtering requires them. |
| How granular is publication evidence? | Latest sourced decision per title-specific variant. | Append-only evidence history and format-specific plans if decisions may differ across media. |
| How should goals interact? | Lowest priority number wins recommendations. Report progress independently, count both media separately and exclude unconfirmed slots from published totals. | Combine goals or count unknowns as gaps. Decide whether an explicit wanted choice should also count as an acceptable substitute. |
| How should boxes count? | An includes_product link describes an actual component. overlaps_content means shared text or material. Neither grants ownership. | Later add release-level component IDs, quantity, provenance and opt-in confirmation for exact included releases. Show “available in box” separately. Never double-count cost or infer a standalone purchase. Propagation remains unapproved. |
| How much transaction history? | Current state per unit with optional line price, no automatic currency conversion. | Add event history for returns, transfers, partial refunds or prior ownership if needed. |
| Who reads the catalogue? | Signed-in collectors, controlled editorial writes and private photos. | Public reads require licensing and a separate publication review. |
| How long can devices be offline? | Explicit expiry and snapshot recovery with preserved drafts. | Choose retention, account purge and conflict resolution policy before implementing a journal. |
