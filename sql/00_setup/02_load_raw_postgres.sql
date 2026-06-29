-- =============================================================================
-- Phase 0 · Load the Olist CSVs into the raw schema (PostgreSQL)
-- -----------------------------------------------------------------------------
-- Run AFTER 01_create_raw_schema.sql, from the project root, with psql:
--
--   psql "postgresql://olist:olist@localhost:5432/olist" -f sql/00_setup/02_load_raw_postgres.sql
--
-- Uses \copy (client-side) so it works without the server having filesystem
-- access to the CSVs, and resolves paths relative to psql's working directory
-- (the project root). FORMAT csv handles the quoted text fields and embedded
-- commas/newlines in review comments.
-- =============================================================================

\set ON_ERROR_STOP on

\echo Loading customers...
\copy raw.customers FROM 'data/raw/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading geolocation...
\copy raw.geolocation FROM 'data/raw/olist_geolocation_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading orders...
\copy raw.orders FROM 'data/raw/olist_orders_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading order_items...
\copy raw.order_items FROM 'data/raw/olist_order_items_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading order_payments...
\copy raw.order_payments FROM 'data/raw/olist_order_payments_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading order_reviews...
\copy raw.order_reviews FROM 'data/raw/olist_order_reviews_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading products...
\copy raw.products FROM 'data/raw/olist_products_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading sellers...
\copy raw.sellers FROM 'data/raw/olist_sellers_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading category translation...
\copy raw.product_category_translation FROM 'data/raw/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true);

\echo Done. Row counts:
SELECT 'customers'   AS table, count(*) FROM raw.customers
UNION ALL SELECT 'geolocation',         count(*) FROM raw.geolocation
UNION ALL SELECT 'orders',              count(*) FROM raw.orders
UNION ALL SELECT 'order_items',         count(*) FROM raw.order_items
UNION ALL SELECT 'order_payments',      count(*) FROM raw.order_payments
UNION ALL SELECT 'order_reviews',       count(*) FROM raw.order_reviews
UNION ALL SELECT 'products',            count(*) FROM raw.products
UNION ALL SELECT 'sellers',             count(*) FROM raw.sellers
UNION ALL SELECT 'category_translation',count(*) FROM raw.product_category_translation
ORDER BY 1;
