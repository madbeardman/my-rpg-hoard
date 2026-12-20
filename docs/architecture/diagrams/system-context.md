# System context

Solid arrows show current use of sample screens. Dashed arrows are planned. External integrations are possibilities only.

```mermaid
flowchart LR
  C[Collector] --> M[Android and iOS app]
  C --> W[Desktop web app]
  M -.-> S[Planned Supabase backend]
  W -.-> S
  S -.-> E[Possible future external libraries and publishers]
```
