-- =============================================================================
-- Phase 1 · Build the dimensional model (star schema / fact constellation)
-- -----------------------------------------------------------------------------
-- Input:  raw.*  (landed by sql/00_setup)
-- Output: model.*  -- conformed dimensions + two fact tables at different grains
--
-- Decisions encoded here come from sql/01_profiling/profile_raw.sql:
--   * Analysis window = 2017-01-01 .. 2018-08-31 (dense months); tails flagged.
--   * "Valid sale" = order_status NOT IN ('canceled','unavailable').
--   * Reviews deduped to the latest review per order (raw has 814 dup ids).
--   * Product category -> English, else Portuguese, else 'unknown'.
--   * Revenue measured from order_items (price+freight), never from payments.
--   * Surrogate keys on dimensions; facts carry the SKs + degenerate order_id.
--
-- Re-runnable: drops and rebuilds the model schema each time.
--   Get-Content sql/02_model/01_build_model.sql | docker compose exec -T db psql -U olist -d olist
-- =============================================================================

\set ON_ERROR_STOP on

DROP SCHEMA IF EXISTS model CASCADE;
CREATE SCHEMA model;

-- ---------------------------------------------------------------------------
-- Dimensions
-- ---------------------------------------------------------------------------

-- dim_customer: grain = customer_unique_id (the real person). raw.customers has
-- one row per per-order customer_id, so collapse to the stable unique id.
CREATE TABLE model.dim_customer AS
SELECT row_number() OVER (ORDER BY customer_unique_id) AS customer_sk,
       customer_unique_id,
       customer_city,
       customer_state
FROM (
    SELECT DISTINCT ON (customer_unique_id)
           customer_unique_id, customer_city, customer_state
    FROM raw.customers
    ORDER BY customer_unique_id, customer_id
) c;

ALTER TABLE model.dim_customer ADD PRIMARY KEY (customer_sk);
CREATE UNIQUE INDEX ix_dim_customer_nk ON model.dim_customer (customer_unique_id);

-- dim_product: resolve category to English (fallback Portuguese, then 'unknown').
CREATE TABLE model.dim_product AS
SELECT row_number() OVER (ORDER BY p.product_id) AS product_sk,
       p.product_id,
       COALESCE(t.product_category_name_english,
                p.product_category_name,
                'unknown')                        AS category,
       p.product_category_name                    AS category_pt,
       p.product_weight_g,
       p.product_length_cm,
       p.product_height_cm,
       p.product_width_cm,
       p.product_photos_qty
FROM raw.products p
LEFT JOIN raw.product_category_translation t
       ON t.product_category_name = p.product_category_name;

ALTER TABLE model.dim_product ADD PRIMARY KEY (product_sk);
CREATE UNIQUE INDEX ix_dim_product_nk ON model.dim_product (product_id);

-- dim_seller
CREATE TABLE model.dim_seller AS
SELECT row_number() OVER (ORDER BY seller_id) AS seller_sk,
       seller_id,
       seller_city,
       seller_state
FROM raw.sellers;

ALTER TABLE model.dim_seller ADD PRIMARY KEY (seller_sk);
CREATE UNIQUE INDEX ix_dim_seller_nk ON model.dim_seller (seller_id);

-- dim_date: one row per calendar day across the full raw range. is_analysis_window
-- marks the dense 2017-01..2018-08 span used for trend reporting.
CREATE TABLE model.dim_date AS
SELECT d::date                                        AS date_key,
       extract(year    FROM d)::int                   AS year,
       extract(quarter FROM d)::int                   AS quarter,
       extract(month   FROM d)::int                   AS month,
       to_char(d, 'Mon')                              AS month_name,
       to_char(d, 'YYYY-MM')                          AS year_month,
       extract(day     FROM d)::int                   AS day_of_month,
       extract(isodow  FROM d)::int                   AS iso_dow,
       to_char(d, 'Dy')                               AS day_name,
       (extract(isodow FROM d) >= 6)                  AS is_weekend,
       (d::date BETWEEN DATE '2017-01-01' AND DATE '2018-08-31') AS is_analysis_window
FROM generate_series(DATE '2016-09-01', DATE '2018-10-31', INTERVAL '1 day') AS g(d);

ALTER TABLE model.dim_date ADD PRIMARY KEY (date_key);

-- ---------------------------------------------------------------------------
-- Fact 1 · fact_order_items  (grain: one physical order line)
-- ---------------------------------------------------------------------------
CREATE TABLE model.fact_order_items AS
SELECT oi.order_id,
       oi.order_item_id,
       dc.customer_sk,
       dp.product_sk,
       ds.seller_sk,
       o.order_purchase_timestamp::date              AS purchase_date_key,
       o.order_status,
       (o.order_status NOT IN ('canceled','unavailable')) AS is_valid_sale,
       oi.price,
       oi.freight_value,
       (oi.price + oi.freight_value)                 AS gross_item_value
FROM raw.order_items oi
JOIN raw.orders    o  ON o.order_id    = oi.order_id
JOIN raw.customers rc ON rc.customer_id = o.customer_id
JOIN model.dim_customer dc ON dc.customer_unique_id = rc.customer_unique_id
JOIN model.dim_product  dp ON dp.product_id  = oi.product_id
JOIN model.dim_seller   ds ON ds.seller_id   = oi.seller_id;

ALTER TABLE model.fact_order_items ADD PRIMARY KEY (order_id, order_item_id);
CREATE INDEX ix_foi_customer ON model.fact_order_items (customer_sk);
CREATE INDEX ix_foi_product  ON model.fact_order_items (product_sk);
CREATE INDEX ix_foi_seller   ON model.fact_order_items (seller_sk);
CREATE INDEX ix_foi_date     ON model.fact_order_items (purchase_date_key);

-- ---------------------------------------------------------------------------
-- Fact 2 · fact_orders  (grain: one order)
-- ---------------------------------------------------------------------------
CREATE TABLE model.fact_orders AS
WITH item_rollup AS (
    SELECT order_id,
           count(*)                      AS items_count,
           sum(price)                    AS product_total,
           sum(freight_value)            AS freight_total,
           sum(price + freight_value)    AS order_revenue
    FROM raw.order_items
    GROUP BY order_id
),
pay_rollup AS (
    SELECT order_id,
           sum(payment_value)                                  AS payment_total,
           max(payment_installments)                           AS max_installments,
           string_agg(DISTINCT payment_type, ',' ORDER BY payment_type) AS payment_types
    FROM raw.order_payments
    GROUP BY order_id
),
review_rollup AS (
    SELECT DISTINCT ON (order_id) order_id, review_score
    FROM raw.order_reviews
    ORDER BY order_id, review_creation_date DESC NULLS LAST
)
SELECT o.order_id,
       dc.customer_sk,
       o.order_status,
       (o.order_status NOT IN ('canceled','unavailable'))     AS is_valid_sale,
       o.order_purchase_timestamp::date                       AS purchase_date_key,
       o.order_purchase_timestamp,
       o.order_delivered_customer_date,
       o.order_estimated_delivery_date,
       -- delivery metrics (NULL when not delivered -- arithmetic on NULL stays NULL)
       (o.order_delivered_customer_date::date - o.order_purchase_timestamp::date)  AS delivery_days,
       (o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date) AS delivery_vs_estimate_days,
       CASE WHEN o.order_delivered_customer_date IS NOT NULL
            THEN o.order_delivered_customer_date > o.order_estimated_delivery_date END AS is_late,
       ir.items_count,
       ir.product_total,
       ir.freight_total,
       ir.order_revenue,
       pr.payment_total,
       pr.max_installments,
       pr.payment_types,
       rr.review_score
FROM raw.orders o
JOIN raw.customers rc ON rc.customer_id = o.customer_id
JOIN model.dim_customer dc ON dc.customer_unique_id = rc.customer_unique_id
LEFT JOIN item_rollup   ir ON ir.order_id = o.order_id
LEFT JOIN pay_rollup    pr ON pr.order_id = o.order_id
LEFT JOIN review_rollup rr ON rr.order_id = o.order_id;

ALTER TABLE model.fact_orders ADD PRIMARY KEY (order_id);
CREATE INDEX ix_fo_customer ON model.fact_orders (customer_sk);
CREATE INDEX ix_fo_date     ON model.fact_orders (purchase_date_key);

-- ---------------------------------------------------------------------------
-- Build summary
-- ---------------------------------------------------------------------------
\echo Model built. Row counts:
SELECT 'dim_customer'    AS object, count(*) FROM model.dim_customer
UNION ALL SELECT 'dim_product',     count(*) FROM model.dim_product
UNION ALL SELECT 'dim_seller',      count(*) FROM model.dim_seller
UNION ALL SELECT 'dim_date',        count(*) FROM model.dim_date
UNION ALL SELECT 'fact_order_items',count(*) FROM model.fact_order_items
UNION ALL SELECT 'fact_orders',     count(*) FROM model.fact_orders
ORDER BY 1;
