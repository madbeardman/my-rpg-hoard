# Shared catalogue

Implemented locally · Products can span editions and ranges. A variant can have evidence without any actual issue. Language and identifiers belong to releases. See [constraints](../database.md).

```mermaid
erDiagram
    game_systems ||--o{ game_editions : defines
    game_editions ||--o{ product_editions : supports
    products ||--o{ product_editions : matches
    publishers ||--o{ product_publishers : publishes
    products ||--o{ product_publishers : credits
    publishers |o--o{ product_ranges : labels
    product_ranges ||--o{ range_memberships : groups
    products ||--o{ range_memberships : joins
    product_types |o--o{ products : classifies
    products ||--o{ product_links : source
    products ||--o{ product_links : target
    products ||--o{ variants : defines
    variant_categories |o--o{ variants : normalises
    variants ||--o| variant_intentions : evidence
    variants ||--o{ releases : issued
    formats ||--o{ releases : presents
    releases ||--o{ release_images : depicts
    releases ||--o{ release_identifiers : indexed
```
