# Security boundaries

Grants, RLS and the restricted editor role are implemented locally. Client sign-in, the gateway connection and Storage are planned. A valid session identifies the caller. Each operation still needs authorisation.

```mermaid
flowchart TB
  subgraph Untrusted
    C[Mobile and web clients]
  end
  C -.-> A[Future client sign-in]
  A -.-> C
  C -.-> API[Data API and RPC]
  API --> G[PostgreSQL grants and RLS]
  G -->|read| K[Shared catalogue]
  G -->|owner only| U[Personal records]
  C -.-> O[Future Storage policies]
  O -->|owner only| F[Private discovery photographs]
  E[Restricted catalogue administration] --> R[Explicit role and catalogue RPC]
  R --> G
  G -->|authorised editor only| K
```
