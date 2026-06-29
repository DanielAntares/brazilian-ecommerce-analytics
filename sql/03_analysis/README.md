# Phase 2 — Analytical SQL library

One business question per file, each foregrounding a specific technique. All run
on the `model` star schema; scope is valid sales (excl. canceled/unavailable) in
the dense window **2017-01 → 2018-08** unless noted.

| File | Question | Technique | Headline result |
|---|---|---|---|
| [01_revenue_trends.sql](01_revenue_trends.sql) | Revenue trend? | `LAG`, `SUM() OVER` | R$137k/mo → ~R$1M/mo; YoY decel 700%→50% |
| [02_category_performance.sql](02_category_performance.sql) | Top categories? | `DENSE_RANK`, ratio-to-window, Pareto | Top 5 of 74 cats = 39%; ~18 cats = 80% |
| [03_rfm_segmentation.sql](03_rfm_segmentation.sql) | Best customers? | `NTILE(5)`, CASE segments | Champions 16% of customers = 31% of revenue |
| [04_repeat_vs_single.sql](04_repeat_vs_single.sql) | Repeat economics? | conditional agg | 97% buy once (94% of revenue); repeats worth ~2x |
| [05_cohort_retention.sql](05_cohort_retention.sql) | Retention? | self-join + month offset pivot | <1% repurchase after month 0 |
| [06_delivery_performance.sql](06_delivery_performance.sql) | Ops failures? | `FILTER`, date diffs | 8% late; late = 2.57★ vs on-time 4.29★ |
| [07_geographic.sql](07_geographic.sql) | Where? | rollup + ratio-to-window | SP 37% of revenue; SP+RJ+MG = 62% |
| [08_payments.sql](08_payments.sql) | How they pay? | bands, join raw→model | 78% credit; installments scale with basket |
| [09_create_report_views.sql](09_create_report_views.sql) | — | builds 5 `report.*` views for Power BI | v_monthly_revenue, v_category_pareto, v_rfm, v_cohort_retention, v_state_summary |
| [10_payment_views.sql](10_payment_views.sql) | — | builds 2 more `report.*` views (payments) | v_payment_mix, v_installments |

## Run

```powershell
# any single query:
Get-Content sql/03_analysis/01_revenue_trends.sql | docker compose exec -T db psql -U olist -d olist

# (re)build the Power BI views (run both):
Get-Content sql/03_analysis/09_create_report_views.sql | docker compose exec -T db psql -U olist -d olist
Get-Content sql/03_analysis/10_payment_views.sql       | docker compose exec -T db psql -U olist -d olist
```

The dashboard uses these views for the SQL-heavy, fixed-scope analytics (RFM,
cohort retention, payment mix, Pareto). Interactive Executive-page visuals
(revenue trend, MoM growth, top states) instead use **DAX measures over the
`model` star schema**, so they respond to the year slicer.

## A note on honesty (RFM & cohorts)

This marketplace is ~97% one-time buyers, so **Frequency barely varies**. The RFM
query scores Frequency with an explicit CASE (not `NTILE`, which would split tied
rows meaninglessly) and leans segments on Recency + Monetary. Cohort retention is
included to demonstrate the technique *and* to quantify the near-total absence of
repeat buying — which is exactly the finding that motivates a retention strategy.
