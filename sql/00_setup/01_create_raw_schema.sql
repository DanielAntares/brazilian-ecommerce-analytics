-- =============================================================================
-- Phase 0 · Raw schema (PostgreSQL)
-- -----------------------------------------------------------------------------
-- Lands the 9 Olist CSVs as-is into a `raw` schema. Philosophy: load raw data
-- with minimal transformation so the source stays auditable; cleaning, type
-- tightening and integrity constraints happen in the modeling layer (Phase 1).
--
-- Notes on a few deliberate choices:
--   * ZIP code prefixes are stored as TEXT, not INT — Brazilian CEPs can carry
--     leading zeros that an integer type would silently destroy.
--   * Timestamp columns are nullable: undelivered orders legitimately have no
--     delivery date, etc.
--   * Source misspellings ("lenght") are preserved here to match the CSV
--     headers exactly; they get renamed in the model layer.
--   * PKs are declared only on tables that are genuinely unique. The reviews
--     table has known duplicate review_ids, so it is left key-less in raw.
-- =============================================================================

DROP SCHEMA IF EXISTS raw CASCADE;
CREATE SCHEMA raw;

-- Customers: one row per order-scoped customer key. customer_unique_id is the
-- stable person; customer_id changes per order.
CREATE TABLE raw.customers (
    customer_id              TEXT PRIMARY KEY,
    customer_unique_id       TEXT NOT NULL,
    customer_zip_code_prefix TEXT,
    customer_city            TEXT,
    customer_state           CHAR(2)
);

-- Geolocation: many rows per ZIP prefix (one per geocoded point). Not unique.
CREATE TABLE raw.geolocation (
    geolocation_zip_code_prefix TEXT,
    geolocation_lat             DOUBLE PRECISION,
    geolocation_lng             DOUBLE PRECISION,
    geolocation_city            TEXT,
    geolocation_state           CHAR(2)
);

CREATE TABLE raw.orders (
    order_id                      TEXT PRIMARY KEY,
    customer_id                   TEXT NOT NULL,
    order_status                  TEXT,
    order_purchase_timestamp      TIMESTAMP,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

-- Order items: grain is (order_id, order_item_id). One physical product line.
CREATE TABLE raw.order_items (
    order_id            TEXT,
    order_item_id       INT,
    product_id          TEXT,
    seller_id           TEXT,
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10,2),
    freight_value       NUMERIC(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE raw.order_payments (
    order_id             TEXT,
    payment_sequential   INT,
    payment_type         TEXT,
    payment_installments INT,
    payment_value        NUMERIC(10,2),
    PRIMARY KEY (order_id, payment_sequential)
);

-- Reviews: review_id is NOT unique in the source (a review can map to multiple
-- orders, and there are exact dup rows). No PK here on purpose.
CREATE TABLE raw.order_reviews (
    review_id               TEXT,
    order_id                TEXT,
    review_score            INT,
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

CREATE TABLE raw.products (
    product_id                 TEXT PRIMARY KEY,
    product_category_name      TEXT,
    product_name_lenght        INT,   -- [sic] source misspelling, fixed in model
    product_description_lenght INT,   -- [sic]
    product_photos_qty         INT,
    product_weight_g           NUMERIC,
    product_length_cm          NUMERIC,
    product_height_cm          NUMERIC,
    product_width_cm           NUMERIC
);

CREATE TABLE raw.sellers (
    seller_id                TEXT PRIMARY KEY,
    seller_zip_code_prefix   TEXT,
    seller_city              TEXT,
    seller_state             CHAR(2)
);

CREATE TABLE raw.product_category_translation (
    product_category_name         TEXT PRIMARY KEY,
    product_category_name_english TEXT
);
