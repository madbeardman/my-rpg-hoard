# Acquisition lifecycle

Implemented in the database. Historical imports may start directly in a former state. Each diagram is a view of the same [holding or entitlement](../database.md). Refunds are separate purchase records. No transition records a repayment.

## Physical acquisition

```mermaid
stateDiagram-v2
  [*] --> ordered
  [*] --> owned
  [*] --> awaiting_release
  ordered --> awaiting_release
  ordered --> owned
  awaiting_release --> owned
  ordered --> cancelled
  awaiting_release --> cancelled
```

## Digital entitlements

```mermaid
stateDiagram-v2
  [*] --> awaiting_release
  [*] --> awaiting_claim
  awaiting_release --> awaiting_claim
  awaiting_release --> fulfilled
  awaiting_claim --> fulfilled
  awaiting_release --> revoked
  awaiting_claim --> revoked
  fulfilled --> [*]
```

Fulfilment links one received copy. A direct digital purchase may create an owned holding without a claim.

## Crowdfunding commitments

```mermaid
stateDiagram-v2
  [*] --> pledged
  pledged --> ordered
  pledged --> awaiting_release
  pledged --> owned
  pledged --> cancelled
  ordered --> awaiting_release
  ordered --> owned
  ordered --> cancelled
  awaiting_release --> cancelled
  awaiting_release --> owned
```

## Historical ownership

```mermaid
stateDiagram-v2
  [*] --> owned
  owned --> returned
  owned --> sold
  owned --> gifted
  owned --> lost
  owned --> disposed
```

Only owned counts. Keep the original received date and acquisition links after exit. Cancellation precedes receipt. A later acquisition gets a new copy ID.
