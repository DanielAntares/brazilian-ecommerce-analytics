-- =============================================================================
-- Q8 · Payment behaviour
-- Business question: How do customers pay, and how big is installment usage?
-- Techniques: join the raw payment lines back to the modeled fact for the
--             valid-sale / window filter; aggregate by type and installment band.
-- Note: an order can have several payment rows (e.g. multiple vouchers), so this
--       counts payment lines by type, and value is summed from those lines.
-- =============================================================================

-- 8a. Payment-method mix
\echo 8a. Payment method mix
SELECT
    op.payment_type,
    count(*)                                                AS payment_lines,
    count(DISTINCT op.order_id)                             AS orders,
    round(avg(op.payment_installments), 2)                 AS avg_installments,
    round(sum(op.payment_value), 0)                        AS total_value,
    round(100.0 * sum(op.payment_value) / SUM(sum(op.payment_value)) OVER (), 1) AS pct_value
FROM raw.order_payments op
JOIN model.fact_orders fo ON fo.order_id = op.order_id
JOIN model.dim_date    d  ON d.date_key  = fo.purchase_date_key
WHERE fo.is_valid_sale
  AND d.is_analysis_window
GROUP BY op.payment_type
ORDER BY total_value DESC;

-- 8b. Installment bands (credit cards): do bigger baskets get financed?
\echo 8b. Installment bands
SELECT
    CASE
        WHEN op.payment_installments <= 1 THEN '1 (no installments)'
        WHEN op.payment_installments BETWEEN 2 AND 3  THEN '2-3'
        WHEN op.payment_installments BETWEEN 4 AND 6  THEN '4-6'
        WHEN op.payment_installments BETWEEN 7 AND 10 THEN '7-10'
        ELSE '11+'
    END                                                    AS installment_band,
    count(*)                                               AS payment_lines,
    round(avg(op.payment_value), 2)                        AS avg_payment_value
FROM raw.order_payments op
JOIN model.fact_orders fo ON fo.order_id = op.order_id
JOIN model.dim_date    d  ON d.date_key  = fo.purchase_date_key
WHERE fo.is_valid_sale
  AND d.is_analysis_window
  AND op.payment_type = 'credit_card'
GROUP BY installment_band
ORDER BY min(op.payment_installments);
