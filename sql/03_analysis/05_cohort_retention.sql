-- =============================================================================
-- Q5 · Cohort retention (acquisition-month cohorts)
-- Business question: Of customers acquired in a given month, what share comes
--                    back to buy in later months?
-- Techniques: find each customer's first-order month, compute a month offset for
--             every subsequent order, then pivot cohort x offset into retention %.
--
-- Data note: with ~97% one-time buyers, retention past offset 0 is very low by
-- construction. This is included to demonstrate the technique AND to quantify the
-- (poor) retention as a finding -- the recommendation it drives is a retention
-- program, since there's almost none today.
-- =============================================================================

WITH first_order AS (
    SELECT customer_sk,
           min(purchase_date_key) AS first_date
    FROM model.fact_orders
    WHERE is_valid_sale
    GROUP BY customer_sk
),
activity AS (
    SELECT fo.customer_sk,
           to_char(f.first_date, 'YYYY-MM') AS cohort_month,
           -- whole months between first order and this order
           (date_part('year',  fo.purchase_date_key) - date_part('year',  f.first_date)) * 12
         + (date_part('month', fo.purchase_date_key) - date_part('month', f.first_date)) AS month_offset
    FROM model.fact_orders fo
    JOIN first_order f ON f.customer_sk = fo.customer_sk
    WHERE fo.is_valid_sale
),
cohort_size AS (
    SELECT cohort_month, count(DISTINCT customer_sk) AS cohort_customers
    FROM activity
    WHERE month_offset = 0
    GROUP BY cohort_month
)
SELECT
    a.cohort_month,
    cs.cohort_customers,
    a.month_offset::int                                          AS month_offset,
    count(DISTINCT a.customer_sk)                                AS active_customers,
    round(100.0 * count(DISTINCT a.customer_sk) / cs.cohort_customers, 2) AS retention_pct
FROM activity a
JOIN cohort_size cs ON cs.cohort_month = a.cohort_month
WHERE a.month_offset BETWEEN 0 AND 6     -- first 6 months after acquisition
GROUP BY a.cohort_month, cs.cohort_customers, a.month_offset
ORDER BY a.cohort_month, a.month_offset;
