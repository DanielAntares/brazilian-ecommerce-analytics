# Brazilian E-Commerce — Insights & Recommendations

**▶ [Live dashboard](https://app.powerbi.com/view?r=eyJrIjoiNDY0YmVmNDEtNDMyOC00OTcxLWJlODUtZDFhZjkxNGRjZDM1IiwidCI6IjM0ODViOTYzLTgyYmEtNGE2Zi04MTBmLWI1Y2MyMjZmZjg5OCIsImMiOjEwfQ%3D%3D)**

_Based on the Olist Brazilian marketplace, valid-sale orders in the dense window
**2017-01 → 2018-08** (~97.9k orders, **R$15.7M** revenue). Methodology and
caveats at the end; every figure is reproducible from the SQL in
[../sql/03_analysis/](../sql/03_analysis/)._

---

## Executive summary

Two patterns define this marketplace's performance, and each points to a clear
action:

1. **It grows by *acquiring* customers, not keeping them.** 97% of customers buy
   exactly once, and repurchase after the first month is **under 1%** across every
   cohort. Yet repeat buyers are worth roughly **2×** more. → **Build a
   retention engine** — the single biggest untapped lever.
2. **Delivery reliability is the largest satisfaction driver.** Late orders score
   **2.6★ vs 4.3★** for on-time — a 1.7-star penalty — and lateness is
   concentrated in remote regions and promo peaks. → **Fix delivery reliability**,
   especially for distant states.

Secondary findings: revenue is healthily **diversified** across categories (no
single-category dependency), and **credit/installment financing drives larger
baskets**.

---

## 1. Growth & revenue

![Executive overview](figures/01-executive-overview.png)

- Monthly revenue climbed from **R$137k (Jan 2017)** to **~R$1M** and then
  **plateaued** through 2018; YoY growth decelerated from triple digits to ~50%.
  The Nov 2017 (Black Friday) peak is the single biggest month.
- Revenue is **diversified**: the top 5 of 74 categories make up ~39%, and it
  takes ~18 categories (the top quarter) to reach 80%. No single category the
  business depends on — resilient, but no concentrated lever either.

**Implication:** the easy acquisition-led growth has matured. Future growth has to
come from **getting more value per customer** (retention, basket size) rather than
just adding new buyers.

## 2. Customers — acquisition without retention *(the headline)*

![Customers](figures/02-customers.png)

- **97% of customers purchase only once**, and those one-time buyers generate
  **94% of revenue**. Cohort retention is **<1%** in every month after the first.
- But **repeat customers are worth ~2×** (R$308 vs R$161 average), and RFM shows
  **16% of customers ("Champions") drive 31% of revenue**, while ~40% sit in
  "At Risk" / "Hibernating".

**Recommendation — launch a first-repeat-purchase program.** Post-purchase
follow-up, a loyalty/points incentive, and category-appropriate replenishment
nudges. Prioritize: (a) **protect Champions** (small group, outsized value), and
(b) **reactivate At-Risk/Hibernating** (40% of the base). Even lifting repeat rate
a few points compounds, because repeat buyers already spend ~2× more.

## 3. Operations — delivery drives satisfaction

![Operations](figures/03-operations.png)

- **8% of orders arrive late**, and late deliveries average **2.6★ vs 4.3★** for
  on-time. The pronounced **1★ review spike** is largely delivery-driven.
- Lateness concentrates in the remote **North/Northeast** (AL, MA, CE run
  **15–24%** late) versus **São Paulo at 5.9%**, and spikes in **promo months**
  (21% late in Mar 2018) — i.e., it's a **logistics-distance + capacity** problem.

**Recommendation — improve delivery reliability where it's worst.** Tighten carrier
SLAs and add capacity for distant states, set **more realistic delivery estimates**
for those regions (managing expectations alone lifts reviews), and **pre-scale
fulfilment around promotional peaks**. This is the most direct lever on the review
score, which in turn affects marketplace ranking and repeat intent.

## 4. Products & payments

![Products & Payments](figures/04-products-payments.png)

- **Credit card is 78% of value**; **installments scale tightly with basket size**
  (R$96 for a single payment → R$331 at 7–10 installments). Financing enables
  larger orders.
- **Freight averages ~17%** of item price, and runs higher for remote states —
  compounding the delivery problem above.

**Recommendation — lean into installments to lift AOV** (surface installment
options prominently at checkout), and **revisit freight strategy for distant
regions** (subsidized thresholds or regional fulfilment) to protect both
conversion and satisfaction.

---

## Recommendations (prioritized)

| # | Priority | Action | Why |
|---|---|---|---|
| 1 | **High** | First-repeat-purchase / retention program | Repeat buyers worth ~2×; retention ≈ 0 today — the biggest untapped lever |
| 2 | **High** | Improve delivery reliability (remote states + promo peaks) | Late delivery is the #1 driver of 1★ reviews (2.6★ vs 4.3★) |
| 3 | Medium | Promote installment financing | Financing correlates with 2–3× larger baskets |
| 4 | Medium | Concentrate merchandising on the top ~10 categories | They already drive ~62% of revenue |

---

## Method & caveats

- **Pipeline:** Olist's 9 public CSVs → PostgreSQL `raw` schema → a documented
  **star schema** (`fact_order_items`, `fact_orders` + conformed dimensions) →
  an analytical SQL library + report views → Power BI. Fully reproducible from
  the repo.
- **Scope:** "valid sales" exclude `canceled`/`unavailable` orders; the analysis
  window is the dense **2017-01 → 2018-08** (sparse boundary months trimmed).
- **Caveats (read these):**
  - Olist's category mix includes inherently **one-off purchase** categories
    (furniture, electronics), so *some* low repeat is structural, not purely a
    retention failure — though <1% monthly retention is still a genuine red flag.
  - Reviews are **self-selected** (vocal extremes), so the distribution reflects
    the *loud* minority; the late-delivery → low-score link is corroborated by the
    on-time/late comparison, so the direction holds.
  - The window is **~2 years**; treat trends as directional.
  - All figures are **revenue**, not **profit** — no margin data, so "focus on the
    top categories" is a hypothesis, not a final call.
