-- =============================================================================
-- Phase 0 · Load the Olist CSVs into the raw schema (Dockerized Postgres)
-- -----------------------------------------------------------------------------
-- Use this when Postgres runs in the Docker container from docker-compose.yml,
-- which mounts ./data/raw -> /data (read-only) inside the container. Because the
-- CSVs live on the server's filesystem here, we use server-side COPY (faster
-- than \copy and path-agnostic to the client).
--
-- Run from the project root (PowerShell), after `docker compose up -d` and after
-- creating the schema:
--
--   Get-Content sql/00_setup/02_load_raw_docker.sql | docker compose exec -T db psql -U olist -d olist
--
-- (No local psql install needed -- psql runs inside the container.)
-- =============================================================================

\set ON_ERROR_STOP on

\echo Loading customers...
COPY raw.customers FROM '/data/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading geolocation...
COPY raw.geolocation FROM '/data/olist_geolocation_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading orders...
COPY raw.orders FROM '/data/olist_orders_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading order_items...
COPY raw.order_items FROM '/data/olist_order_items_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading order_payments...
COPY raw.order_payments FROM '/data/olist_order_payments_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading order_reviews...
COPY raw.order_reviews FROM '/data/olist_order_reviews_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading products...
COPY raw.products FROM '/data/olist_products_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading sellers...
COPY raw.sellers FROM '/data/olist_sellers_dataset.csv' WITH (FORMAT csv, HEADER true);

\echo Loading category translation...
COPY raw.product_category_translation FROM '/data/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true);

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
