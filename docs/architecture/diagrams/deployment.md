# Development and deployment

The CI workflow defines separate application and disposable database jobs. No deployment workflow exists. Docker is optional for local database work and absent from both application builds.

```mermaid
flowchart TB
  subgraph Current
    Mac[Local development machine] --> Expo[Expo Go on Pixel 7]
    Mac --> Bundles[Android and iOS JavaScript bundles]
    Mac --> Web[Local Next.js]
    Mac -->|Optional database testing| Docker[Docker Desktop and local Supabase]
    Mac --> GH[GitHub]
    GH --> CI[GitHub Actions quality gates]
    CI --> QA[Application tests and bundles]
    CI --> DB[Disposable Supabase tests]
  end
  subgraph Future
    V[Vercel web app] --> S[Hosted Supabase]
    A[Android application] --> S
    I[iOS application] --> S
  end
```

The Pixel 7 has been tested. iOS bundle generation does not establish physical iOS testing. The future group shows intended destinations only.
