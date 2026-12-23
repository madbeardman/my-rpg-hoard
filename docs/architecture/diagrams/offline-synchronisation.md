# Offline synchronisation

Step 9 proposal. Step 2C implements [database foundations](../database-operations.md) only. No network is needed for the first two sequences.

## Offline barcode lookup

```mermaid
sequenceDiagram
  actor Collector
  participant App
  participant SQLite
  Collector->>App: Scan barcode
  App->>SQLite: Find all local candidates and owner facts
  SQLite-->>App: Matches and snapshot date
  alt No local match
    App-->>Collector: Offer discovery with original barcode
  else Multiple matches
    App-->>Collector: Choose the actual release
  else One match
    App-->>Collector: Show ownership and recommendation separately
  end
```

## Offline purchase

```mermaid
sequenceDiagram
  actor Collector
  participant App
  participant SQLite
  Collector->>App: Record purchase and copies
  App->>App: Allocate stable UUIDs and mutation ID
  App->>SQLite: Atomically save records and queued change with base versions
  SQLite-->>App: Committed locally
  App-->>Collector: Saved on device, pending sync
```

## Reconnection, replay and conflict

```mermaid
sequenceDiagram
  participant Local as SQLite
  participant Sync
  participant API as Authorised server
  Sync->>Local: Read pending changes for current user
  Local-->>Sync: Drafts, mutation IDs and base versions
  Sync->>API: Submit parent and children together
  API->>API: Check owner, replay ID and versions
  alt Accepted or already applied
    API-->>Sync: Authoritative versions and receipt
    Sync->>Local: Apply result and acknowledge matching draft atomically
    Sync->>API: Pull changes since cursor
    API-->>Sync: Records, deletions and watermark
    Sync->>Local: Apply batch and advance cursor together
  else Version conflict or deletion
    API-->>Sync: Current authorised state or tombstone
    Sync->>Local: Keep original draft and record conflict separately
    Note over Local,Sync: Resolve explicitly before a new submission
  else Lost response
    Sync->>Local: Keep queued change for same-ID retry
  end
```
