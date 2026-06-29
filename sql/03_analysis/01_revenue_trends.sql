-- =============================================================================
-- Q1 · Revenue trends over time
-- Business question: How is revenue trending month over month and year over year?
-- Techniques: aggregate in a CTE, then LAG() for period-over-period change,
--             SUM() OVER (...) for a running cumulative total.
-- Scope: valid sales (excl. canceled/unavailable), dense window 2017-01..2018-08.
-- =============================================================================

WITH monthly AS (
    SELECT d.year_month,
           count(DISTINCT fo.order_id)         AS orders,
           sum(fo.order_revenue)               AS revenue
    FROM model.fact_orders fo
    JOIN model.dim_date d ON d.date_key = fo.purchase_date_key
    WHERE fo.is_valid_sale
      AND d.is_analysis_window
    GROUP BY d.year_month
)
SELECT
    year_month,
    orders,
    round(revenue, 2)                                                       AS revenue,
    -- absolute and % change vs the previous month
    round(revenue - LAG(revenue) OVER (ORDER BY year_month), 2)             AS mom_change,
    round(100.0 * (revenue / NULLIF(LAG(revenue) OVER (ORDER BY year_month), 0) - 1), 1) AS mom_pct,
    -- year-over-year: compare to 12 months earlier
    round(100.0 * (revenue / NULLIF(LAG(revenue, 12) OVER (ORDER BY year_month), 0) - 1), 1) AS yoy_pct,
    -- cumulative revenue to date
    round(SUM(revenue) OVER (ORDER BY year_month), 2)                       AS running_total
FROM monthly
ORDER BY year_month;
