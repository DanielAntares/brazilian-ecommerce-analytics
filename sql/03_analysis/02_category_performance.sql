-- =============================================================================
-- Q2 · Category performance & Pareto (80/20)
-- Business question: Which product categories drive revenue, and how concentrated
--                    is revenue across them?
-- Techniques: DENSE_RANK() for ranking, ratio-to-window (x / SUM() OVER ()) for
--             share of total, and a windowed running SUM ordered by revenue for
--             the cumulative Pareto curve.
-- =============================================================================

WITH cat AS (
    SELECT dp.category,
           sum(foi.gross_item_value)        AS revenue,
           count(*)                         AS items,
           count(DISTINCT foi.order_id)     AS orders
    FROM model.fact_order_items foi
    JOIN model.dim_product dp ON dp.product_sk = foi.product_sk
    JOIN model.dim_date    d  ON d.date_key   = foi.purchase_date_key
    WHERE foi.is_valid_sale
      AND d.is_analysis_window
    GROUP BY dp.category
)
SELECT
    DENSE_RANK() OVER (ORDER BY revenue DESC)                               AS rank,
    category,
    round(revenue, 0)                                                      AS revenue,
    items,
    orders,
    -- this category's share of total revenue
    round(100.0 * revenue / SUM(revenue) OVER (), 1)                       AS pct_of_total,
    -- cumulative share when categories are ordered big -> small (the Pareto line)
    round(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 1) AS cumulative_pct
FROM cat
ORDER BY revenue DESC;
