# Personal records

Implemented locally · users denotes auth.users. Each private child also matches its parent on user_id. Optional endpoints reflect exclusive target choices. Refunds belong to a purchase independently of copies. See [constraints](../database.md).

```mermaid
erDiagram
    products |o--o{ discoveries : resolves
    products |o--o{ preferences : title
    releases |o--o{ preferences : issue
    game_editions |o--o{ goals : edition
    product_ranges |o--o{ goals : range
    goals ||--o{ goal_titles : selects
    products ||--o{ goal_titles : selected
    goals ||--o{ goal_variants : ranks
    variant_categories |o--o{ goal_variants : category
    variants |o--o{ goal_variants : exact
    purchases ||--o{ purchase_items : contains
    products |o--o{ purchase_items : provisional
    releases |o--o{ purchase_items : specified
    releases ||--o{ holdings : copies
    releases ||--o{ entitlements : rights
    purchase_items |o--o| holdings : direct
    purchase_items |o--o| entitlements : grants
    purchases ||--o{ refunds : reimbursed
    entitlements |o--o| holdings : fulfilled
    users ||--o{ purchases : owns
    users ||--o{ refunds : owns
    users ||--o{ purchase_items : owns
    users ||--o{ holdings : owns
    users ||--o{ entitlements : owns
    users ||--o{ preferences : owns
    users ||--o{ goals : owns
    users ||--o{ goal_titles : owns
    users ||--o{ goal_variants : owns
    users ||--o{ discoveries : owns
```
