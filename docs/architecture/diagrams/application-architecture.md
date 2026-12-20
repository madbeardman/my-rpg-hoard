# Application architecture

Both interfaces import the shared package today. Future adapters own platform and Supabase types. The domain stays independent.

```mermaid
flowchart TB
  subgraph Today
    M[React Native and Expo Router] --> D[Shared TypeScript domain]
    W[Next.js and Tailwind CSS] --> D
  end
  subgraph Planned
    A[Mobile data adapter] --> L[SQLite]
    L <--> Y[Sync engine]
    B[Web data adapter] --> API[Supabase Data API and RPC]
    Y --> API
    A --> H[Supabase Auth]
    B --> H
    API --> P[PostgreSQL]
    A --> S[Supabase Storage]
    B --> S
  end
  M -.-> A
  W -.-> B
```
