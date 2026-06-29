-- =============================================================================
-- Q6 · Delivery performance & its impact on satisfaction
-- Business question: How often do we deliver late, where is it worst, and what
--                    does lateness cost us in review scores?
-- Techniques: filtered aggregation, FILTER clause, and a per-state late-rate
--             ranked by volume. Scope: delivered orders (is_late IS NOT NULL).
-- =============================================================================

-- 6a. Overall: on-time vs late -- delivery time and review impact
\echo 6a. On-time vs late (overall)
SELECT
    CASE WHEN is_late THEN 'late' ELSE 'on-time' END AS delivery,
    count(*)                          AS orders,
    round(100.0 * count(*) / SUM(count(*)) OVER (), 1) AS pct_orders,
    round(avg(delivery_days), 1)      AS avg_delivery_days,
    round(avg(review_score), 2)       AS avg_review_score
FROM model.fact_orders
WHERE is_late IS NOT NULL
  AND review_score IS NOT NULL
GROUP BY is_late
ORDER BY is_late;

-- 6b. Late rate by customer state (where ops hurt most), top 12 by volume
\echo 6b. Late rate by state (top 12 by order volume)
SELECT
    dc.customer_state,
    count(*)                                                   AS delivered_orders,
    count(*) FILTER (WHERE fo.is_late)                         AS late_orders,
    round(100.0 * count(*) FILTER (WHERE fo.is_late) / count(*), 1) AS late_rate_pct,
    round(avg(fo.delivery_days), 1)                            AS avg_delivery_days,
    round(avg(fo.review_score), 2)                             AS avg_review_score
FROM model.fact_orders fo
JOIN model.dim_customer dc ON dc.customer_sk = fo.customer_sk
WHERE fo.is_late IS NOT NULL
GROUP BY dc.customer_state
ORDER BY delivered_orders DESC
LIMIT 12;

-- 6c. Monthly late-rate trend (is the operation improving?)
\echo 6c. Monthly late-rate trend
SELECT
    d.year_month,
    count(*)                                                   AS delivered_orders,
    round(100.0 * count(*) FILTER (WHERE fo.is_late) / count(*), 1) AS late_rate_pct,
    round(avg(fo.delivery_days), 1)                            AS avg_delivery_days
FROM model.fact_orders fo
JOIN model.dim_date d ON d.date_key = fo.purchase_date_key
WHERE fo.is_late IS NOT NULL
  AND d.is_analysis_window
GROUP BY d.year_month
ORDER BY d.year_month;
