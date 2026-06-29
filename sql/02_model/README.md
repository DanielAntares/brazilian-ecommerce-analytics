# Phase 1 — Dimensional model (star schema)

> Status: **built.** See [01_build_model.sql](01_build_model.sql) — the single,
> re-runnable script that creates the `model` schema. Cleaning rules were
> finalized from [../01_profiling/profile_raw.sql](../01_profiling/profile_raw.sql)
> (partial months trimmed via `is_analysis_window`, reviews deduped,
> one-purchase-heavy customers noted, etc.).
>
> Built sizes: dim_customer 96,096 · dim_product 32,951 · dim_seller 3,095 ·
> dim_date 791 · fact_order_items 112,650 · fact_orders 99,441.

## Target grain

**`fact_order_items`** — one row per physical product line in an order
(`order_id` + `order_item_id`). This is the most flexible grain: order- and
customer-level metrics roll up from it cleanly, and item-level detail
(price, freight, product, seller) stays available.

## Tables (as built)

A two-fact constellation sharing conformed dimensions:

| Table | Grain | Key columns |
|---|---|---|
| `fact_order_items` | order line | order_id, order_item_id, customer_sk, product_sk, seller_sk, purchase_date_key, is_valid_sale, price, freight_value, gross_item_value |
| `fact_orders` | order | order_id, customer_sk, purchase_date_key, order_status, is_valid_sale, delivery_days, is_late, items_count, order_revenue, payment_total, max_installments, review_score |
| `dim_customer` | unique customer | customer_sk, customer_unique_id, customer_city, customer_state |
| `dim_product` | product | product_sk, product_id, category (English), category_pt, weight/dimensions |
| `dim_seller` | seller | seller_sk, seller_id, seller_city, seller_state |
| `dim_date` | day | date_key, year, quarter, month, year_month, is_weekend, is_analysis_window |

> No separate `dim_geography` — state/city are denormalized onto `dim_customer`
> and `dim_seller`. Order attributes stay on `fact_orders` (degenerate), not a
> separate `dim_order`.

## Cleaning rules applied (decided from profiling)

- **Valid sale** = `order_status NOT IN ('canceled','unavailable')` → flagged via
  `is_valid_sale` on both facts.
- **Analysis window** 2017-01 → 2018-08 → flagged via `dim_date.is_analysis_window`
  (the sparse 2016 / late-2018 scrap months are excluded from reporting).
- **Reviews** deduped to the latest review per order (raw had 814 dup `review_id`s).
- **Product category** resolved to English, else Portuguese, else `'unknown'`.
- `order_items` had **0 orphans**, so the fact uses clean inner joins.
- **Revenue** is measured from `order_items` (price + freight), never from payments.

## Conventions

- Schema name: `model`.
- Surrogate keys on dimensions; degenerate `order_id` kept on the facts.
- Each dimension/fact built via a documented `CREATE TABLE ... AS SELECT` with
  PKs + indexes, so the lineage from `raw` is readable.
