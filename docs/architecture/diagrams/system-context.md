# System context

Solid arrows show current use of sample screens. Dashed arrows are planned. External integrations are possibilities only. The local schema exists, with no client integration.

```mermaid
flowchart LR
  C[Collector] --> M[Android and iOS app]
  C --> W[Desktop web app]
  M -.-> S[Future hosted Supabase]
  W -.-> S
  S -.-> E[Possible future external libraries and publishers]
```
