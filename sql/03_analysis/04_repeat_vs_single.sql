-- =============================================================================
-- Q4 · Repeat vs single-purchase economics
-- Business question: How much of the business depends on one-time buyers, and is
--                    there a repeat-customer base worth investing in?
-- Techniques: per-customer rollup, then conditional bucketing with ratio-to-window
--             to show each group's share of customers AND of revenue.
-- =============================================================================

WITH per_customer AS (
    SELECT customer_sk,
           count(DISTINCT order_id) AS orders,
           sum(order_revenue)       AS revenue
    FROM model.fact_orders
    WHERE is_valid_sale
    GROUP BY customer_sk
)
SELECT
    CASE WHEN orders = 1 THEN 'single-purchase' ELSE 'repeat (2+)' END AS buyer_type,
    count(*)                                                AS customers,
    round(100.0 * count(*) / SUM(count(*)) OVER (), 1)      AS pct_customers,
    round(sum(revenue), 0)                                  AS revenue,
    round(100.0 * sum(revenue) / SUM(sum(revenue)) OVER (), 1) AS pct_revenue,
    round(avg(revenue), 2)                                  AS avg_customer_value
FROM per_customer
GROUP BY buyer_type
ORDER BY revenue DESC;
