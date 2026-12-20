# Security boundaries

Target design only. Application authentication, grants and RLS policies have yet to be implemented. A valid session identifies the caller. Each operation still needs authorisation.

```mermaid
flowchart TB
  subgraph Untrusted
    C[Mobile and web clients]
  end
  C --> A[Supabase Auth]
  A -->|session| C
  C -->|verified token| API[Data API and RPC]
  API --> G[PostgreSQL grants and RLS]
  G -->|read| K[Shared catalogue]
  G -->|owner only| U[Personal records]
  C -->|verified token| O[Storage object policies]
  O -->|owner only| F[Private discovery photographs]
  E[Restricted catalogue administration] --> R[Editor checks and audited writes]
  R --> G
  G -->|authorised editor only| K
```
