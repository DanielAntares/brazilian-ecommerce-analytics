-- =============================================================================
-- Report layer · Payment views for the Products & Payments page
-- -----------------------------------------------------------------------------
-- Payments live at the raw order-payment-line grain (multiple lines per order),
-- which is awkward to model as a fact, so we pre-aggregate them in SQL here.
-- Scope matches the rest of the report: valid sales, analysis window.
--
--   Get-Content sql/03_analysis/10_payment_views.sql | docker compose exec -T db psql -U olist -d olist
-- =============================================================================

\set ON_ERROR_STOP on

-- Payment-method mix: value and order count per payment type.
CREATE OR REPLACE VIEW report.v_payment_mix AS
SELECT op.payment_type,
       count(DISTINCT op.order_id)                                  AS orders,
       round(avg(op.payment_installments), 2)                       AS avg_installments,
       round(sum(op.payment_value), 0)                              AS total_value,
       round(100.0 * sum(op.payment_value) / SUM(sum(op.payment_value)) OVER (), 1) AS pct_value
FROM raw.order_payments op
JOIN model.fact_orders fo ON fo.order_id = op.order_id
JOIN model.dim_date    d  ON d.date_key  = fo.purchase_date_key
WHERE fo.is_valid_sale AND d.is_analysis_window
GROUP BY op.payment_type;

-- Installment bands (credit card only): does financing scale with basket size?
CREATE OR REPLACE VIEW report.v_installments AS
SELECT CASE
           WHEN op.payment_installments <= 1             THEN '1 (none)'
           WHEN op.payment_installments BETWEEN 2 AND 3  THEN '2-3'
           WHEN op.payment_installments BETWEEN 4 AND 6  THEN '4-6'
           WHEN op.payment_installments BETWEEN 7 AND 10 THEN '7-10'
           ELSE '11+'
       END                                       AS installment_band,
       min(op.payment_installments)              AS band_sort,
       count(*)                                  AS payment_lines,
       round(avg(op.payment_value), 2)           AS avg_payment_value
FROM raw.order_payments op
JOIN model.fact_orders fo ON fo.order_id = op.order_id
JOIN model.dim_date    d  ON d.date_key  = fo.purchase_date_key
WHERE fo.is_valid_sale AND d.is_analysis_window AND op.payment_type = 'credit_card'
GROUP BY installment_band;

\echo == v_payment_mix ==
SELECT * FROM report.v_payment_mix ORDER BY total_value DESC;
\echo == v_installments ==
SELECT * FROM report.v_installments ORDER BY band_sort;
