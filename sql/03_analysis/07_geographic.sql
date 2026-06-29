-- =============================================================================
-- Q7 · Geographic distribution (for the Power BI map)
-- Business question: Where are our customers and revenue concentrated?
-- Techniques: dimension rollup + ratio-to-window for each state's revenue share.
-- =============================================================================

SELECT
    dc.customer_state,
    count(DISTINCT fo.order_id)                              AS orders,
    round(sum(fo.order_revenue), 0)                          AS revenue,
    round(100.0 * sum(fo.order_revenue) / SUM(sum(fo.order_revenue)) OVER (), 1) AS pct_revenue,
    round(avg(fo.order_revenue), 2)                          AS avg_order_value,
    round(avg(fo.review_score), 2)                           AS avg_review_score
FROM model.fact_orders fo
JOIN model.dim_customer dc ON dc.customer_sk = fo.customer_sk
JOIN model.dim_date     d  ON d.date_key    = fo.purchase_date_key
WHERE fo.is_valid_sale
  AND d.is_analysis_window
GROUP BY dc.customer_state
ORDER BY revenue DESC;
