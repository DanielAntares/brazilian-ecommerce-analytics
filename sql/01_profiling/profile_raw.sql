-- =============================================================================
-- Phase 1 (prep) · Profiling the raw data
-- -----------------------------------------------------------------------------
-- Before modeling, understand what's actually in the tables: volume, coverage,
-- key uniqueness, referential gaps, and the categorical values we'll group by.
-- Findings here drive the cleaning decisions in 02_model/.
-- Runs on both PostgreSQL and DuckDB.
-- =============================================================================

-- 1. Date coverage and order volume by month -- defines the analysis window.
--    (Olist is known to be sparse at both ends; we'll likely trim partial months.)
SELECT date_trunc('month', order_purchase_timestamp) AS order_month,
       count(*)                                       AS orders
FROM raw.orders
GROUP BY 1
ORDER BY 1;

-- 2. Order status distribution -- which statuses count as "real" revenue?
SELECT order_status, count(*) AS orders,
       round(100.0 * count(*) / sum(count(*)) OVER (), 2) AS pct
FROM raw.orders
GROUP BY order_status
ORDER BY orders DESC;

-- 3. Null coverage on the order lifecycle timestamps -- how complete is the
--    delivery funnel? (approved -> carrier -> delivered)
SELECT
    count(*)                                                 AS total_orders,
    count(*) FILTER (WHERE order_approved_at IS NULL)            AS missing_approved,
    count(*) FILTER (WHERE order_delivered_carrier_date IS NULL) AS missing_carrier,
    count(*) FILTER (WHERE order_delivered_customer_date IS NULL)AS missing_delivered
FROM raw.orders;

-- 4. Key uniqueness checks -- confirm the grain assumptions before modeling.
--    review_id is expected to have duplicates; the others should be clean.
SELECT 'orders.order_id'            AS key, count(*) - count(DISTINCT order_id)  AS dup_keys FROM raw.orders
UNION ALL
SELECT 'customers.customer_id',          count(*) - count(DISTINCT customer_id)        FROM raw.customers
UNION ALL
SELECT 'products.product_id',            count(*) - count(DISTINCT product_id)         FROM raw.products
UNION ALL
SELECT 'sellers.seller_id',              count(*) - count(DISTINCT seller_id)          FROM raw.sellers
UNION ALL
SELECT 'reviews.review_id (expect dups)',count(*) - count(DISTINCT review_id)          FROM raw.order_reviews;

-- 5. Referential integrity -- do order_items point at orders/products/sellers
--    that actually exist? Orphans become a cleaning decision.
SELECT
    count(*)                                                              AS order_items,
    count(*) FILTER (WHERE o.order_id   IS NULL)                          AS missing_order,
    count(*) FILTER (WHERE p.product_id IS NULL)                          AS missing_product,
    count(*) FILTER (WHERE s.seller_id  IS NULL)                          AS missing_seller
FROM raw.order_items oi
LEFT JOIN raw.orders   o ON o.order_id   = oi.order_id
LEFT JOIN raw.products p ON p.product_id = oi.product_id
LEFT JOIN raw.sellers  s ON s.seller_id  = oi.seller_id;

-- 6. Customers: how many orders does a repeat buyer place? (Drives whether
--    cohort/retention analysis has enough signal -- Olist is famously
--    one-purchase-heavy, which is itself a finding.)
SELECT orders_per_customer, count(*) AS num_customers
FROM (
    SELECT c.customer_unique_id, count(DISTINCT o.order_id) AS orders_per_customer
    FROM raw.orders o
    JOIN raw.customers c ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
) t
GROUP BY orders_per_customer
ORDER BY orders_per_customer;

-- 7. Product category coverage -- how many products lack a category, and how
--    many categories are missing an English translation?
SELECT
    count(*)                                                AS products,
    count(*) FILTER (WHERE p.product_category_name IS NULL)  AS missing_category,
    count(*) FILTER (WHERE t.product_category_name_english IS NULL
                     AND p.product_category_name IS NOT NULL) AS untranslated_category
FROM raw.products p
LEFT JOIN raw.product_category_translation t
       ON t.product_category_name = p.product_category_name;

-- 8. Payments sanity -- payment types in use, and do order payment totals line
--    up with item price + freight? (large gaps flag data issues / vouchers)
SELECT payment_type, count(*) AS rows,
       round(sum(payment_value)::numeric, 2) AS total_value
FROM raw.order_payments
GROUP BY payment_type
ORDER BY total_value DESC;
