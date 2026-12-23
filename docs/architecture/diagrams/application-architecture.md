# Application architecture

Both interfaces import the shared package today. Future adapters own platform and Supabase types. The domain stays independent.

```mermaid
flowchart TB
  subgraph Today
    RPC[Local restricted RPCs] --> P[PostgreSQL with RLS]
    M[React Native and Expo Router] --> D[Shared TypeScript domain]
    W[Next.js and Tailwind CSS] --> D
  end
  subgraph Planned
    A[Mobile data adapter] --> L[SQLite]
    L <--> Y[Sync engine]
    B[Web data adapter] --> API[Supabase client integration]
    Y --> API
    A --> H[Supabase Auth]
    B --> H
    A --> S[Supabase Storage]
    B --> S
  end
  API -.-> RPC
  M -.-> A
  W -.-> B
```
