# Collection decisions

Planned domain logic over implemented records. [Rules and examples](../collection-rules.md) govern both flows. Run them independently for the selected release and present the results together.

## Identification and facts

```mermaid
flowchart TD
  B[Barcode] --> N{Candidate count}
  N -->|None| U[Unknown locally or save discovery]
  N -->|Many| P[Choose release]
  P --> X[Count exact currently owned copies]
  N -->|One| X
  X --> V[Check alternative variants and media owned]
  V --> H[Separate previous ownership from current copies]
  H --> Q[Check orders, pledges and digital rights]
  Q --> F[Show facts and pending acquisitions]
```

## Intent and eligibility

```mermaid
flowchart TD
  R[Selected release] --> P{Explicit release, medium or product preference}
  P -->|Yes| I[Display highest ranked explicit intent]
  P -->|No| G[Use highest priority goal or unclassified]
  R --> S{Applicable goal slot}
  S -->|No| O[Outside goal]
  S -->|Yes| V{Matches required medium and variant}
  V -->|Yes| E[Eligible candidate]
  V -->|No| T[Check title-specific publication evidence]
  T --> A{Alternative permitted by goal and evidence}
  A -->|Yes| E
  A -->|No| D[Outside goal or unresolved]
  R --> C[Check current fulfilment and pending acquisitions]
  E --> J
  C --> J[Explain recommendation and avoid duplicate purchase]
  I --> J
  G --> J
  O --> J
  D --> J
```

## Count each slot once

```mermaid
flowchart TD
  A{Deliberately outside goal} -->|Yes| B[Excluded]
  A -->|No| C{Eligibility and publication resolved}
  C -->|No| D[Unresolved]
  C -->|Yes| E{Qualifying currently owned copy}
  E -->|Yes| F[Fulfilled]
  E -->|No| G[Outstanding]
  G --> H{Qualifying commitment or right}
  H -->|Yes| I[Pending]
  H -->|No| J[Missing]
```

Historical ownership is informational. Crowdfunding and preorder alone create no personal commitment. Wanted alone never changes eligibility. Explicit overrides and exclusions follow the written rules. Pending orders suppress duplicate prompts without completing a slot.
