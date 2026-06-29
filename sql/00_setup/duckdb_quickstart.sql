-- =============================================================================
-- Phase 0 · DuckDB zero-install path
-- -----------------------------------------------------------------------------
-- Creates a local olist.duckdb with the raw tables read straight from the CSVs.
-- Run from the project root:
--
--   duckdb olist.duckdb -f sql/00_setup/duckdb_quickstart.sql
--
-- DuckDB's read_csv_auto infers types and handles quoting/empties, so this is
-- the fastest way to start writing analytical SQL. (The Power BI phase targets
-- Postgres via its native connector; the analytical queries are written to run
-- on both.)
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS raw;

CREATE OR REPLACE TABLE raw.customers AS
    SELECT * FROM read_csv_auto('data/raw/olist_customers_dataset.csv', header=true);

CREATE OR REPLACE TABLE raw.geolocation AS
    SELECT * FROM read_csv_auto('data/raw/olist_geolocation_dataset.csv', header=true);

CREATE OR REPLACE TABLE raw.orders AS
    SELECT * FROM read_csv_auto('data/raw/olist_orders_dataset.csv', header=true);

CREATE OR REPLACE TABLE raw.order_items AS
    SELECT * FROM read_csv_auto('data/raw/olist_order_items_dataset.csv', header=true);

CREATE OR REPLACE TABLE raw.order_payments AS
    SELECT * FROM read_csv_auto('data/raw/olist_order_payments_dataset.csv', header=true);

CREATE OR REPLACE TABLE raw.order_reviews AS
    SELECT * FROM read_csv_auto('data/raw/olist_order_reviews_dataset.csv', header=true);

CREATE OR REPLACE TABLE raw.products AS
    SELECT * FROM read_csv_auto('data/raw/olist_products_dataset.csv', header=true);

CREATE OR REPLACE TABLE raw.sellers AS
    SELECT * FROM read_csv_auto('data/raw/olist_sellers_dataset.csv', header=true);

CREATE OR REPLACE TABLE raw.product_category_translation AS
    SELECT * FROM read_csv_auto('data/raw/product_category_name_translation.csv', header=true);

-- Sanity check
SELECT 'customers' AS table, count(*) AS rows FROM raw.customers
UNION ALL SELECT 'geolocation',          count(*) FROM raw.geolocation
UNION ALL SELECT 'orders',               count(*) FROM raw.orders
UNION ALL SELECT 'order_items',          count(*) FROM raw.order_items
UNION ALL SELECT 'order_payments',       count(*) FROM raw.order_payments
UNION ALL SELECT 'order_reviews',        count(*) FROM raw.order_reviews
UNION ALL SELECT 'products',             count(*) FROM raw.products
UNION ALL SELECT 'sellers',              count(*) FROM raw.sellers
UNION ALL SELECT 'category_translation', count(*) FROM raw.product_category_translation
ORDER BY 1;
