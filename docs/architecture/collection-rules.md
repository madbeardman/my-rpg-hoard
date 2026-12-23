# What should the collector see?

The [database](database.md) stores these facts. Recommendation and completeness calculation remain planned domain work. Evaluate against the current owner's live data and a consistent catalogue snapshot. Keep these as pure domain decisions over ordinary values, independent of database clients. Return facts, recommendation, reasons and evidence separately.

## A scan in a shop

1. Resolve all matching releases. Zero candidates means **Unknown product**. Offer to save a discovery with no product ID. Offline, label this “No match in downloaded catalogue” with the last successful sync date. Several candidates mean **Choose release**. Show each candidate's copy count and distinguishing details. Do not combine their facts.
2. For a confirmed candidate show exact release facts first, then other variants and media of the same product. Never infer ownership from another title, a linked supplement, identical barcode, receipt alone or overlapping box contents.
3. Show a recommendation and its reason, including whether it came from the user or a goal. State the specific missing medium or variant. Never use colour alone. Use readable labels, counts and screen-reader text, with source and date available for negative publication claims.

| Label | Positive evidence and presentation |
| --- | --- |
| Owned | Count owned holdings by exact release. Separately report “Owned in another edition of this title” with the actual variant and format. Count only state owned. Show other language and format copies by name. |
| Previously owned | Returned, sold, gifted, lost or disposed. Preserve receipt evidence even when the date is unknown. Never count these copies. |
| Cancelled | A commitment ended before receipt. Neither previously owned nor pending. Refund status comes from actual repayments. |
| Ordered or Pledged | Show only matching ordered or pledged rows and counts. Keep existing copies visible. Neither completes a goal. |
| Entitled | A live right awaiting claim or release. Show the library and action if known. A fulfilled right is history alongside its copy. A revoked right provides no claim. |
| Awaiting claim | The right is claimable. Suggest claiming before buying another copy. |
| Awaiting release | A promised holding or digital right explicitly awaits release. Publication news alone cannot create a personal commitment. |
| Needed | Explicit needed intent or an active, unsatisfied goal where this release qualifies. When supply is pending show “Needed · already ordered” or “Claim pending” and suppress a duplicate buy suggestion. |
| Wanted | Explicit wanted intent. Does not make a non-preferred version an acceptable substitute. May coexist with ownership, for example when seeking another copy. |
| Interested | Explicit interest without commitment. Do not infer a missing required copy. |
| Not interested | Explicit refusal or applicable not_interested goal. Hide purchase prompts while retaining historical facts. |
| Unclassified | No decision or an explicit instruction to defer. Distinguish an identified but unclassified release from an unknown product. |

A new pledge can later become ordered, awaiting release, owned or cancelled. Receipt cannot be undone by a refund. Leaving the collection changes the current state while preserving receipt and purchase history. Each unit has one current delivery state. Distinct units and rights can show multiple states simultaneously. Preserve purchase origin such as crowdfunding when delivery changes. Never suggest buying when the scanned unit is already owned unless the user has explicitly requested another. An unavailable historical release can still be found second-hand.

## Preferences and completeness

Apply the first explicit preference in this order — exact release, product for this medium, product for either medium, then the highest priority applicable goal (lowest number), finally unclassified. Within a goal, an exact variant selector outranks a category match. Resolve distinct goals independently for progress and expose disagreements. Skipped titles outside a selection have no rule. A row with unclassified suppresses automatic recommendations. Removing it resumes inheritance. Changing a decision never edits ownership or evidence.

For active goals construct the denominator as follows.

1. Take distinct products in the edition or range, intersecting selected_titles with goal_titles. Physical and digital title scopes require a known published issue of that medium. Include historical issues. Keep announcements, crowdfunding, preorder, unresolved evidence and cancelled-only titles outside the published denominator with separate counts. Prepublication labels alone do not imply publication. A published issue has a past or present published_on or current, out_of_print or discontinued status. Reject future publication dates paired with already-published states.
2. For any variant, one eligible version satisfies a title. For preferred, count preferred copies first, then permitted alternatives. For exclusive, accept only selected variants. For all_variants enumerate one requirement per published variant, never per reprint. Apply preferences before finalising requirements. Explicit not_interested excludes that candidate, excluding a slot only when all candidates are deliberately excluded. Report exclusions separately. Explicit needed on an otherwise excluded release creates an individual target. Wanted or interested changes the recommendation without adding a mandatory slot. An explicitly accepted alternative via needed can fulfil the title slot if owned, without rewriting the goal. Standalone targets outside that goal remain separate.
3. Physical_only or digital_only requires one copy of that medium. Either needs one of the two. Both requires an acceptable copy in **each** medium, potentially different variants for title-level goals. If one required medium is undocumented, mark the slot unresolved. Physical_with_complimentary counts physical completion and separately tracks outstanding free digital rights. It never implies digital ownership or a requirement to buy a PDF.
4. For each slot count at most once even with duplicates. Group reprints and translations into the same requirement for that title or variant and required medium. Only currently owned qualifying holdings fulfil it. Mark an unfilled confirmed requirement missing when no commitment or right is pending. Separate previous ownership from that gap. Label acceptable alternatives explicitly and distinguish them from preferred copies. Show fulfilled / eligible published slots, plus unresolved, excluded, announced and pending counts with reasons. Outstanding equals missing plus pending. These sets never overlap. Example — two identical books and an ordered third title against three titles yield 1/3 with one pending. An empty denominator means no eligible releases, never 100%. Do not declare completion with unresolved requirements. Paused and stopped goals retain progress without prompting purchases. Unclassified goals make no recommendation.

### Counting requirements

| Category | Meaning |
| --- | --- |
| Fulfilled | A qualifying copy is currently owned. Duplicates count once. |
| Outstanding | A confirmed requirement is unfulfilled. |
| Pending | Outstanding with a qualifying order, pledge, awaiting-release acquisition or unfulfilled digital right. |
| Missing | Outstanding with none of those commitments or rights. |
| Unresolved | Eligibility or publication evidence still needs clarification. Never label this missing. |
| Excluded | Deliberately outside the requirement. |

The denominator is fulfilled plus outstanding. Report unresolved and excluded counts separately. Former ownership is informational only. Wanted never authorises substitution.

## Variant evidence

A variant choice can reference a reusable category or one title's exact label. A standard version qualifies as an alternative only if selected. Check for preferred releases before considering fallback. A previously published but now scarce version remains a real candidate.

| Evidence for every eligible preferred choice on this title | Decision |
| --- | --- |
| Any published preferred release | Prefer that release. Out of print describes supply, never proof of non-production. An always alternative still qualifies. |
| Unknown, missing evidence or not planned | Show “Preferred variant unconfirmed”. No automatic absence-based fallback. |
| Announced without publication | Show “Preferred variant announced”. Keep it pending. |
| All confirmed absent | Show “Preferred variant unavailable”. A matching confirmed_absent, confirmed_absent_or_cancelled or always alternative is acceptable. |
| Cancelled or a mix of cancelled and confirmed absent | Accept only confirmed_absent_or_cancelled or always alternatives. Show the actual evidence. |

Unknown or conflicting evidence for even one eligible preferred choice blocks absence-based fallback. A title-local selector for another title is inapplicable. If none apply, request clarification. Exclusive has no automatic fallback. No elapsed-time rule changes these results. A release-level decision can override the recommendation immediately. Surface any conflicting evidence for review.

## Acceptance examples

See the [decision flow](diagrams/collection-decisions.md) and [acquisition lifecycle](diagrams/acquisition-lifecycle.md). These are illustrative fixtures supplied by the owner. No verified publication claims or catalogue inserts are implied. Use a provisional format such as hardcover in tests only when a format has not been supplied.

| Scenario | Expected result |
| --- | --- |
| Traveller Core Rulebook Update 2022 | One product, Standard hardcover and historical Limited Edition releases. Owning Standard satisfies any physical title when both fixtures are physical. All variants shows 1/2. The out-of-print Limited Edition remains discoverable. |
| Dragonbane Book of Magic | One product, Standard hardcover and Collector's Edition. Own Standard and mark the Collector's release wanted. A scan reports “Wanted · Standard hardcover already owned”. Ordering Collector's adds Ordered until receipt. |
| Pathfinder NPC Core | Distinct Standard Hardback, Pocket Size, Special Edition and Sketch Edition issues under one product. Model Hardback as format and Pocket Size as publisher variant. With exclusive Sketch and one owned Sketch, a Standard scan reports “Owned in Sketch Edition · Standard outside goal”. Progress 1/1, no purchase prompt. |
| Lands of RuneQuest: Sartar | One real Standard hardcover plus a Collector's Edition variant with confirmed_absent intention only. Source is the owner's report of Chaosium's response. Leave the date unknown unless supplied. Accept Leatherette under the collector category for titles where editorially equivalent. A preferred collector goal allowing Standard on confirmed absence reports “Alternative acceptable”. Owning Standard then fulfils the title. Other RuneQuest titles remain unchanged. |
| Same RuneQuest case with no confirmation | Remove the evidence. Standard remains real. Report “Preferred variant unconfirmed”, pending review. Do not mark a fictitious Collector's release missing. A personal needed override can select Standard now. |
| Book with a Bits and Mortar PDF | One owned hardcover, separate right awaiting claim. Display “Physical owned · PDF entitled · Awaiting claim”. Both remains incomplete until a single linked digital copy is recorded. Replaying the claim creates no second copy. |
| Sell an entire game collection | Mark each owned copy sold. Three previously fulfilled titles now show 0/3 for that active goal, with history and costs intact. Stopping the goal silences prompts separately. |
| Return a £30 book | Mark returned and retain the received date. Previously owned, missing if still required. Gross £30 until and after repayment. A later £30 refund changes net to £0. |
| Keep a partially refunded book | £40 purchase, £5 and £3 repayments on separate dates. Gross £40, refunded £8, net £32. Still owned and complete. |
| Cancel a crowdfunding pledge | Cancel the unreceived commitment. Remove the pending label. A recorded £60 payment stays £60 net until an actual repayment is entered. |
| Buy an identical reprint | Add a second copy against the existing release, even after an ISBN change alone. Two copies, one fulfilled title. |
| Own the French issue | French and English issues of one variant are distinct releases. Owning French fulfils 1/1 language-neutral requirement. English scan still reports zero exact copies. |
| Want Standard but collect Sketch exclusively | Standard can be wanted and even owned without satisfying Sketch. Show Wanted for Standard and missing Sketch until an eligible copy is owned. |
| Own a Dragonbane box | Show overlapping content where documented. The separate hardcover remains unowned and gets no portion of the box price. |
| Crowdfunding without a pledge | A campaign is visible. No personal pledge or published requirement is inferred. An explicit pledge adds a commitment, not a copy. |
| Preorder without a release date | Show preorder availability separately from any personal order. Once published, a qualifying outstanding order is pending. Without an order or other qualifying right the confirmed gap is missing. |
