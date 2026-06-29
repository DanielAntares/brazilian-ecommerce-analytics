-- =============================================================================
-- Report layer · Views for Power BI
-- -----------------------------------------------------------------------------
-- Power BI imports the model.* star schema directly for interactive slicing and
-- DAX measures. These views pre-compute the SQL-heavy derivations that are
-- painful to express in DAX (RFM scoring, cohort pivot, Pareto, MoM/YoY), so the
-- dashboard just visualizes them. Keeping the logic in SQL also means it's
-- version-controlled and testable.
--
--   Get-Content sql/03_analysis/09_create_report_views.sql | docker compose exec -T db psql -U olist -d olist
-- =============================================================================

\set ON_ERROR_STOP on

DROP SCHEMA IF EXISTS report CASCADE;
CREATE SCHEMA report;

-- Monthly revenue with MoM / YoY / running total (mirrors 01_revenue_trends).
CREATE VIEW report.v_monthly_revenue AS
WITH monthly AS (
    SELECT d.year_month,
           count(DISTINCT fo.order_id) AS orders,
           sum(fo.order_revenue)       AS revenue
    FROM model.fact_orders fo
    JOIN model.dim_date d ON d.date_key = fo.purchase_date_key
    WHERE fo.is_valid_sale AND d.is_analysis_window
    GROUP BY d.year_month
)
SELECT year_month,
       orders,
       round(revenue, 2)                                                        AS revenue,
       round(100.0 * (revenue / NULLIF(LAG(revenue)     OVER (ORDER BY year_month), 0) - 1), 1) AS mom_pct,
       round(100.0 * (revenue / NULLIF(LAG(revenue, 12) OVER (ORDER BY year_month), 0) - 1), 1) AS yoy_pct,
       round(SUM(revenue) OVER (ORDER BY year_month), 2)                        AS running_total
FROM monthly;

-- Category revenue + Pareto cumulative share (mirrors 02_category_performance).
CREATE VIEW report.v_category_pareto AS
WITH cat AS (
    SELECT dp.category,
           sum(foi.gross_item_value) AS revenue,
           count(*)                  AS items
    FROM model.fact_order_items foi
    JOIN model.dim_product dp ON dp.product_sk = foi.product_sk
    JOIN model.dim_date    d  ON d.date_key   = foi.purchase_date_key
    WHERE foi.is_valid_sale AND d.is_analysis_window
    GROUP BY dp.category
)
SELECT DENSE_RANK() OVER (ORDER BY revenue DESC)                                AS rank,
       category,
       round(revenue, 0)                                                       AS revenue,
       items,
       round(100.0 * revenue / SUM(revenue) OVER (), 1)                        AS pct_of_total,
       round(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 1) AS cumulative_pct
FROM cat;

-- Per-customer RFM with quintile scores and named segment (one row per customer,
-- so Power BI can slice/aggregate segments freely).
CREATE VIEW report.v_rfm AS
WITH customer_stats AS (
    SELECT customer_sk,
           max(purchase_date_key)   AS last_order_date,
           count(DISTINCT order_id) AS frequency,
           sum(order_revenue)       AS monetary
    FROM model.fact_orders
    WHERE is_valid_sale
    GROUP BY customer_sk
),
ref AS (SELECT max(last_order_date) + 1 AS ref_date FROM customer_stats),
scored AS (
    SELECT cs.customer_sk,
           (r.ref_date - cs.last_order_date)                              AS recency_days,
           cs.frequency,
           cs.monetary,
           NTILE(5) OVER (ORDER BY (r.ref_date - cs.last_order_date) DESC) AS r_score,
           CASE WHEN cs.frequency >= 3 THEN 5 WHEN cs.frequency = 2 THEN 3 ELSE 1 END AS f_score,
           NTILE(5) OVER (ORDER BY cs.monetary ASC)                       AS m_score
    FROM customer_stats cs CROSS JOIN ref r
)
SELECT customer_sk, recency_days, frequency, monetary, r_score, f_score, m_score,
       CASE
           WHEN r_score >= 4 AND m_score >= 4 THEN 'Champions'
           WHEN r_score >= 4 AND m_score >= 3 THEN 'Loyal'
           WHEN r_score >= 4                  THEN 'Recent'
           WHEN r_score =  3 AND m_score >= 3 THEN 'Potential Loyalist'
           WHEN r_score =  3                  THEN 'Needs Attention'
           WHEN r_score =  2                  THEN 'At Risk'
           ELSE 'Hibernating'
       END AS segment
FROM scored;

-- Cohort retention matrix (long form: cohort_month x month_offset).
CREATE VIEW report.v_cohort_retention AS
WITH first_order AS (
    SELECT customer_sk, min(purchase_date_key) AS first_date
    FROM model.fact_orders WHERE is_valid_sale GROUP BY customer_sk
),
activity AS (
    SELECT fo.customer_sk,
           to_char(f.first_date, 'YYYY-MM') AS cohort_month,
           (date_part('year',  fo.purchase_date_key) - date_part('year',  f.first_date)) * 12
         + (date_part('month', fo.purchase_date_key) - date_part('month', f.first_date)) AS month_offset
    FROM model.fact_orders fo
    JOIN first_order f ON f.customer_sk = fo.customer_sk
    WHERE fo.is_valid_sale
),
cohort_size AS (
    SELECT cohort_month, count(DISTINCT customer_sk) AS cohort_customers
    FROM activity WHERE month_offset = 0 GROUP BY cohort_month
)
SELECT a.cohort_month,
       cs.cohort_customers,
       a.month_offset::int AS month_offset,
       count(DISTINCT a.customer_sk) AS active_customers,
       round(100.0 * count(DISTINCT a.customer_sk) / cs.cohort_customers, 2) AS retention_pct
FROM activity a
JOIN cohort_size cs ON cs.cohort_month = a.cohort_month
WHERE a.month_offset BETWEEN 0 AND 6
GROUP BY a.cohort_month, cs.cohort_customers, a.month_offset;

-- State-level rollup for the map (revenue, AOV, review, late rate).
CREATE VIEW report.v_state_summary AS
SELECT dc.customer_state,
       count(DISTINCT fo.order_id)                                AS orders,
       round(sum(fo.order_revenue), 0)                            AS revenue,
       round(avg(fo.order_revenue), 2)                            AS avg_order_value,
       round(avg(fo.review_score), 2)                             AS avg_review_score,
       round(100.0 * count(*) FILTER (WHERE fo.is_late) /
             NULLIF(count(*) FILTER (WHERE fo.is_late IS NOT NULL), 0), 1) AS late_rate_pct
FROM model.fact_orders fo
JOIN model.dim_customer dc ON dc.customer_sk = fo.customer_sk
JOIN model.dim_date     d  ON d.date_key    = fo.purchase_date_key
WHERE fo.is_valid_sale AND d.is_analysis_window
GROUP BY dc.customer_state;

\echo Report views created:
SELECT table_name FROM information_schema.views WHERE table_schema = 'report' ORDER BY table_name;
