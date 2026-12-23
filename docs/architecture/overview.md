# My RPG Hoard architecture

A collector in a shop needs to know what they own, what is on order and whether the item in hand fits their goals. The phone is the primary interface. The desktop companion will support larger catalogue and collection edits.

## What runs today

Version 0.1.0 has two sample screens. Android and iOS use React Native and Expo Router. The desktop site uses Next.js App Router and Tailwind CSS. Both read the application name, version and sample count formatter from `@hoard/domain`. Strict TypeScript, pnpm workspaces and Vitest keep the package independent of UI frameworks. GitHub Actions checks both apps. [Local Supabase](../../supabase/README.md) runs the 27-table PostgreSQL model with RLS, versioned writes and isolated pgTAP and concurrency checks. The workflow includes a separate database job. Neither app connects to it.

## Access and future work

Collectors will read one shared catalogue. Restricted editors manage publication facts. Each collector controls only their personal records and photographs. Database grants, composite owner keys and RLS enforce this boundary. Application sign-in remains future work. The domain will derive recommendations separately from ownership using ordinary values supplied by platform adapters.

Step 2C implements the [schema and write operations](database-operations.md). Step 9 will add mobile SQLite, offline lookup and writes, replay and conflict handling. Preserve unsynchronised work during recovery. No client authentication, scanning, sync or production deployment exists yet.

## Diagram guide

| View | Question |
| --- | --- |
| [System context](diagrams/system-context.md) | Who uses each interface? |
| [Application architecture](diagrams/application-architecture.md) | Which parts are shared or planned? |
| [Catalogue model](diagrams/catalogue-model.md) | How do titles become identifiable issues? |
| [Personal data](diagrams/personal-data-model.md) | How do copies, purchases, rights and refunds relate? |
| [Security boundaries](diagrams/security-boundaries.md) | Where will access be checked? |
| [Offline synchronisation](diagrams/offline-synchronisation.md) | How will offline work survive conflicts? |
| [Collection decisions](diagrams/collection-decisions.md) | How will a scan turn into advice? |
| [Acquisition lifecycle](diagrams/acquisition-lifecycle.md) | When does a copy count? |
| [Deployment](diagrams/deployment.md) | What runs locally and what is planned? |

## Specifications and decisions

- [Database specification](database.md) · [Collection rules and examples](collection-rules.md) · [Security, recovery and testing](database-operations.md)
- [ADR 001 · Workspace](../decisions/001-workspace.md) · [ADR 002 · CI](../decisions/002-ci.md) · [ADR 003 · Database](../decisions/003-database.md)
