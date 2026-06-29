# Brazilian E-Commerce Analytics — SQL → Power BI

**▶ [Live dashboard](https://app.powerbi.com/view?r=eyJrIjoiNDY0YmVmNDEtNDMyOC00OTcxLWJlODUtZDFhZjkxNGRjZDM1IiwidCI6IjM0ODViOTYzLTgyYmEtNGE2Zi04MTBmLWI1Y2MyMjZmZjg5OCIsImMiOjEwfQ%3D%3D)** (Power BI, no login required)  ·  **📄 [Insights & recommendations memo](docs/INSIGHTS.md)**

**What drives revenue, who are the best customers, and where do operations break
down — for a 100k-order Brazilian marketplace?**

A SQL-first analytics project on the public [Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
dataset: nine raw operational tables are loaded into PostgreSQL, modeled into a
clean **star schema**, interrogated with a library of **analytical SQL**
(cohort retention, RFM segmentation, window-function trends), and surfaced in an
interactive **Power BI** dashboard (linked above).

> **Why this project exists.** It mirrors the real analyst workflow: raw
> operational tables in, a documented dimensional model in the middle,
> business-ready answers and a dashboard out. Each tool is used where it's
> strongest — heavy, fixed-scope analytics (RFM, cohort retention, payment mix)
> are precomputed in **SQL views**, while interactive metrics (revenue trends,
> MoM growth, the Pareto) use **DAX measures over the star schema** so they
> respond to slicers.

---

## Key findings

_From valid sales in the dense window 2017-01 → 2018-08 (~97.9k orders, R$15.7M).
Reproduce any of these with the queries in [sql/03_analysis/](sql/03_analysis/)._

- 📈 **Revenue grew fast, then plateaued.** Monthly revenue climbed from R$137k
  (Jan 2017) to ~R$1M and held there through 2018; YoY growth decelerated from
  triple digits to ~50%. Nov 2017 (Black Friday) is the single biggest month.
- 🔁 **The business runs on one-time buyers.** **97% of customers purchased only
  once**, generating 94% of revenue, and repurchase after the first month is
  <1%. Repeat customers (3%) are worth ~2x more (R$308 vs R$161 avg) — a clear,
  untapped retention opportunity, and the project's headline recommendation.
- 🏆 **A few customers carry the revenue.** RFM puts **16% of customers
  ("Champions") behind 31% of revenue**; another 40% are "At Risk"/"Hibernating".
- 📦 **Late delivery is the satisfaction killer.** 8% of orders arrive late, and
  late orders average **2.57★ vs 4.29★** for on-time — a 1.7-star penalty.
  Lateness spikes in promo months (21% late in Mar 2018) and in the Northeast
  (BA, CE ~14–15%) vs São Paulo (5.9%).
- 🗺️ **Geography is top-heavy.** São Paulo alone is **37% of revenue**;
  SP + RJ + MG = 62%. Remote states pay higher AOV but report lower satisfaction.
- 💳 **Credit dominates; installments scale with basket size.** 78% of value is
  credit card; baskets financed over 7–10 installments average R$331 vs R$96 for
  single payment.

---

## Dashboard

Four pages — **Executive · Customers · Operations · Products & Payments** — built
on the star schema with DAX measures, a custom theme, and page navigation.
**[Open the live version ▶](https://app.powerbi.com/view?r=eyJrIjoiNDY0YmVmNDEtNDMyOC00OTcxLWJlODUtZDFhZjkxNGRjZDM1IiwidCI6IjM0ODViOTYzLTgyYmEtNGE2Zi04MTBmLWI1Y2MyMjZmZjg5OCIsImMiOjEwfQ%3D%3D)**

| | |
|---|---|
| ![Executive Overview](docs/figures/01-executive-overview.png) | ![Customers](docs/figures/02-customers.png) |
| ![Operations](docs/figures/03-operations.png) | ![Products & Payments](docs/figures/04-products-payments.png) |

---

## Roadmap

- [x] **Phase 0 — Setup & load.** 9 Olist CSVs loaded into a `raw` schema
      (Postgres via Docker), row counts verified.
- [x] **Phase 1 — Data modeling.** Profiled + cleaned the raw tables, then built
      a documented star schema in `model`: two facts (`fact_order_items`,
      `fact_orders`) + conformed dimensions (customer, product, seller, date).
- [x] **Phase 2 — Analytical SQL.** A query library — one business question per
      file (revenue trends, RFM, cohort retention, category Pareto, delivery,
      geography, payments) — plus 7 `report.*` views exposed for Power BI. See
      [sql/03_analysis/README.md](sql/03_analysis/README.md).
- [x] **Phase 3 — Power BI dashboard.** Four pages (Executive, Customers,
      Operations, Products & Payments) on the star schema, ~15 DAX measures, a
      custom theme and page navigation — **[published live](https://app.powerbi.com/view?r=eyJrIjoiNDY0YmVmNDEtNDMyOC00OTcxLWJlODUtZDFhZjkxNGRjZDM1IiwidCI6IjM0ODViOTYzLTgyYmEtNGE2Zi04MTBmLWI1Y2MyMjZmZjg5OCIsImMiOjEwfQ%3D%3D)**.
- [x] **Phase 4 — Insights memo.** Findings → concrete recommendations in
      [docs/INSIGHTS.md](docs/INSIGHTS.md).
- [ ] **Stretch — dbt.** Formalize transformations + data-quality tests.

## The dataset

Olist Brazilian E-Commerce — ~100k orders (2016–2018) across 9 linked tables:
orders, order_items, customers, sellers, products, payments, reviews,
geolocation, and a category-name translation. See
[data/raw/README.md](data/raw/README.md) for how to obtain it.

## Data model

The raw tables are modeled into a **star schema** (`model` schema) — a two-fact
constellation sharing conformed dimensions. See
[sql/02_model/README.md](sql/02_model/README.md) for grain and cleaning rules.

```mermaid
erDiagram
    DIM_CUSTOMER ||--o{ FACT_ORDERS : has
    DIM_DATE     ||--o{ FACT_ORDERS : on
    DIM_CUSTOMER ||--o{ FACT_ORDER_ITEMS : has
    DIM_PRODUCT  ||--o{ FACT_ORDER_ITEMS : in
    DIM_SELLER   ||--o{ FACT_ORDER_ITEMS : sold_by
    DIM_DATE     ||--o{ FACT_ORDER_ITEMS : on

    FACT_ORDERS {
        text order_id PK
        int customer_sk FK
        date purchase_date_key FK
        numeric order_revenue
        int review_score
        boolean is_late
    }
    FACT_ORDER_ITEMS {
        text order_id PK
        int order_item_id PK
        int product_sk FK
        int seller_sk FK
        numeric gross_item_value
    }
    DIM_CUSTOMER {
        int customer_sk PK
        text customer_state
    }
    DIM_PRODUCT {
        int product_sk PK
        text category
    }
    DIM_SELLER {
        int seller_sk PK
        text seller_state
    }
    DIM_DATE {
        date date_key PK
        text year_month
        boolean is_analysis_window
    }
```

## Quickstart

### Option A — PostgreSQL via Docker (recommended)

No local Postgres/psql install needed — psql runs inside the container. Run
these from the project root in **PowerShell**, with Docker Desktop running:

```powershell
# 1. Get the data first (see data/raw/README.md), then start Postgres:
docker compose up -d

# 2. Create the raw schema:
Get-Content sql/00_setup/01_create_raw_schema.sql | docker compose exec -T db psql -U olist -d olist

# 3. Load the CSVs (server-side COPY from the mounted /data dir):
Get-Content sql/00_setup/02_load_raw_docker.sql | docker compose exec -T db psql -U olist -d olist

# 4. Profile the raw data:
Get-Content sql/01_profiling/profile_raw.sql | docker compose exec -T db psql -U olist -d olist
```

> Have a local `psql` instead? Use [sql/00_setup/02_load_raw_postgres.sql](sql/00_setup/02_load_raw_postgres.sql)
> (client-side `\copy`, relative paths) with `psql -f` from the project root.

### Option B — DuckDB (zero install, one file)

```bash
# Requires the duckdb CLI (https://duckdb.org/docs/installation/)
duckdb olist.duckdb -f sql/00_setup/duckdb_quickstart.sql
```

DuckDB reads the CSVs directly and supports the same analytical SQL (window
functions, CTEs, `NTILE`, etc.), so it's the fastest way to start exploring.
The Power BI phase targets Postgres (native connector).

## Repo structure

```
data/raw/            # the 9 Olist CSVs (git-ignored; see its README)
sql/
  00_setup/          # raw schema DDL + load scripts (Postgres & DuckDB)
  01_profiling/      # data-quality profiling queries
  02_model/          # star-schema DDL (Phase 1)
  03_analysis/       # the analytical query library + report views (Phase 2)
powerbi/             # olist-theme.json (custom theme); .pbix + screenshots
docs/figures/        # ER diagram, screenshots
docker-compose.yml   # local Postgres
RUNBOOK.md           # day-to-day: start the DB, refresh, troubleshoot
```

## Tech

PostgreSQL (or DuckDB), advanced SQL, Power BI + DAX, dimensional modeling,
Docker. Built as a data-analyst portfolio companion to a separate Python/ML
project, [Data Job Market Intelligence](https://github.com/DanielAntares/data-job-market-intelligence).
