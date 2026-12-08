# UKPay – Digital Wallet Analytics

End-to-end data project for a (synthetic) UK digital wallet: **SQL schema → cleaning/ETL → Python analytics → wallet simulation → interactive dashboard**.

| Phase | What | Where |
|---|---|---|
| 1. Database | SQLite schema, validated load, the 3 required queries (+10 more) | `sql/` |
| 2. Analytics | pandas + SQLAlchemy: dominant type, MoM growth, segmentation, wallet engine, 12 figures | `src/ukpay/`, `reports/` |
| 3. Dashboards | Working interactive HTML dashboard (user / merchant / system level, filters); Power BI & Tableau build guides | `docs/index.html`, `dashboards/` |

> **Data is synthetic.** Findings demonstrate the method; they say nothing about real customers.
> **Not included:** a `.pbix` or `.twbx` file — those can only be authored in Power BI Desktop / Tableau Desktop. The HTML dashboard is the working equivalent and the two guides explain how to rebuild it (their DAX/Tableau formulas have not been run in those tools).

## Quick start

```bash
pip install -r requirements.txt
python run_pipeline.py          # builds data/ukpay.db, reports/, data/processed/, docs/index.html
python -m pytest -q             # 39 tests
open docs/index.html            # or serve /docs with GitHub Pages
```
Options: `--no-figures`, `--no-dashboard`. `make pipeline`, `make test`, `make notebook` also work.

## Pipeline

```mermaid
flowchart LR
  A[data/raw CSVs] --> B[stg_* tables, all TEXT]
  B --> C{validate}
  C -->|pass| D[users / merchants / transactions / utility_payments]
  C -->|fail| E[rejected_transactions]
  D --> F[SQL queries + BI views]
  D --> G[pandas analytics]
  D --> H[wallet replay]
  F & G & H --> I[data/processed CSVs]
  I --> J[docs/index.html dashboard]
  G --> K[reports/figures PNG + summary JSON]
```

### Schema
```mermaid
erDiagram
  users ||--o{ transactions : "sends (user_id)"
  users ||--o{ transactions : "receives P2P (recipient_user_id)"
  merchants ||--o{ transactions : "merchant_id"
  transactions ||--o| utility_payments : "Utility only"
```
Full column list: [`docs/data_dictionary.md`](docs/data_dictionary.md).

## Brief → deliverable map

| Requirement | Delivered in |
|---|---|
| Tables Users, Transactions, Merchants, UtilityPayments | `sql/01_schema.sql` |
| 2000+ rows from the CSVs | 2,000 transactions read, 1,986 loaded, 14 quarantined |
| Monthly transaction summary per user | `sql/03_analysis_queries.sql` → `monthly_user_summary` |
| Top merchants by volume | `top_merchants` |
| Average utility bill per user | `avg_utility_bill_per_user` |
| Most frequent transaction type per user | `analytics.dominant_type_per_user` (SQL twin `user_dominant_type`) |
| Month-over-month growth | `analytics.monthly_growth` (SQL twin `monthly_growth`) |
| Segmentation by frequency and average size | `analytics.segment_users` (+ K-Means cross-check) |
| Backend simulation: deduct balances, low-balance reminders | `src/ukpay/wallet.py` |
| Spending-pattern visuals | `reports/figures/*.png` |
| User / merchant / system dashboards with date, demographic, type filters | `docs/index.html` |

Run any named SQL query: `from ukpay.database import run_named_query`; `run_named_query("top_merchants")`.

## Key results
See [`reports/insights.md`](reports/insights.md). Headlines: £566k across 1,986 transactions; Merchant = 59.7 % of value; ~+1.4 %/month compound growth (full months); top-5 merchants = 31 % of merchant value; avg utility bill ≈ £105–113.

## Design decisions & assumptions

* **Polymorphic `RecipientID`** split into `recipient_user_id` / `merchant_id` with FKs and a CHECK (see data dictionary).
* **Quarantine vs flag.** Rows that cannot be attributed (no recipient, dated after the data's end date) are rejected to `rejected_transactions`. Transactions dated *before* the sender's registration (463, 23 %) are **kept and flagged** — dropping them would distort every metric. Details: [`reports/data_quality_report.md`](reports/data_quality_report.md).
* **Currency** assumed GBP. **"Revenue"** = merchant gross value; no fee rate invented.
* **Partial months.** Data spans 15 Jan 2024 – 14 Jan 2025; first/last months are partial and excluded from growth statistics.
* **PII.** E-mail and phone stay in the database only; BI exports and the dashboard contain neither.
* **Money** is handled as integer pence in the wallet engine to avoid float drift.

## Wallet simulation

`wallet.simulate` replays transactions chronologically using each user's balance snapshot as the opening balance. An approved payment debits the sender; P2P credits the recipient; Merchant/Utility credit settlement accounts. Insufficient funds → declined. A conservation check confirms money in = money out.

Result: **44.6 % declined** — an artefact of random opening balances and no top-ups in the data, **not** a finding about wallet behaviour. A sensitivity run (opening balances ×1…×5) shows 44.6 % → 12.0 %. Low-balance reminders (threshold £50) are OVERDRAWN / CRITICAL (< £10) / LOW.

## Limitations
* Synthetic data; registration dates are unrelated to activity; no top-ups, fees, age or gender (so "demographics" filters use registration year and balance band).
* K-Means silhouette is only 0.41, so rule-based segments are business labels rather than discovered clusters.
* No `.pbix` / `.twbx` (see above).

## Publishing the dashboard
Push the repo, then **Settings → Pages → Deploy from branch → `main` / `/docs`**. `docs/index.html` is a single self-contained file (data and Chart.js inlined, no network calls).

## Repo layout
```
sql/            schema, load/clean, analysis queries, BI views
src/ukpay/      database, analytics, wallet, data_quality, bi_export, visuals, dashboard, pipeline
tests/          39 pytest tests (SQL vs pandas cross-checks, wallet conservation, exports)
data/raw|processed, data/ukpay.db
reports/        figures, data-quality report, insights, summary JSON
dashboards/     interactive template + vendored Chart.js, powerbi/, tableau/
notebooks/      UKPay_Analytics.ipynb
docs/           GitHub Pages dashboard + data dictionary
```

## Licence
MIT (code). Bundled Chart.js 4.6.2 is MIT-licensed — see `dashboards/interactive/vendor/LICENSE-chartjs.txt`.
