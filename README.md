# Irk Valley Roasters: Café Sales Model with Slowly Changing Dimensions

A PostgreSQL analytical model for a (fictional) Manchester coffee roaster that sells beans wholesale to cafés. Cafés are periodically reassigned between sales regions, and the business needs revenue reported two ways: **as it was** at the time of sale, and **as it is today** under current regions. The project models the source data, normalises it, designs a star schema, and implements a Type 2 café dimension (with Type 0, Type 1 and Type 6 attributes) loaded nightly inside transactions, followed by data-quality checks and reports.

## Business problem

The Head of Sales needs to:
- report revenue by sales region without rewriting history when a café moves region
- also see all revenue under each café's current region
- keep a café's opening date fixed, even if the CRM later sends a different value
- correct owner and café names without creating new history

## Architecture

```mermaid
flowchart LR
    A[staging.order_export<br/>flat order lines] --> D[warehouse.dim_product]
    B[staging.cafe_snapshot<br/>nightly CRM extract] --> C[warehouse.dim_cafe<br/>SCD Type 2 + 0/1/6]
    A --> F[warehouse.fact_order_line]
    C --> F
    D --> F
    F --> Q[Data-quality checks]
    F --> R[Reports]
```

1. **Staging**: raw extracts from the sales system (order lines) and the CRM (one café snapshot per night).
2. **Dimension load**: the same four-step script runs each night in `BEGIN … COMMIT`: close changed versions → insert new versions and new cafés → Type 1 overwrite → Type 6 current-region overwrite.
3. **Fact load**: each order line is matched to the café version that was valid on the order date.
4. **Checks and reports**: version integrity, reconciliation against staging, and regional revenue reports.

## Data model

Full detail is in [`docs/data_model.md`](docs/data_model.md): entities, cardinality, Mermaid ER diagram, functional dependencies and normalisation to 3NF.

**Fact grain:** one row in `fact_order_line` represents one product within one order, enforced by the primary key (`order_no`, `product_key`).

| Table | Role | Key |
|---|---|---|
| `warehouse.fact_order_line` | Fact | PK (`order_no`, `product_key`); FKs to both dimensions |
| `warehouse.dim_cafe` | SCD dimension | Surrogate `cafe_key`; natural key `cafe_code` |
| `warehouse.dim_product` | Dimension | Surrogate `product_key`; natural key `product_code` |

### SCD handling in `dim_cafe`

| Column | Type | Behaviour |
|---|---|---|
| `sales_region` | Type 2 | Old version closed (`valid_to` = change date), new version opened (`valid_from` = change date, `valid_to` = `9999-12-31`) |
| `cafe_name`, `owner_name` | Type 1 | Overwritten on all versions |
| `date_opened` | Type 0 | First loaded value kept; later CRM values ignored |
| `current_region` | Type 6 | Every version carries the café's current region |

Fact rows find their café version with a half-open range: `valid_from <= order_date AND order_date < valid_to`. A café that moves on 2 March has its old version end on 2 March and its new version start on 2 March, so an order on the move day matches exactly one version, the new one.

## Repository structure

```
irk-valley-roasters-sql/
├── docs/
│   └── data_model.md          # ER model, FDs, normalisation, star design
├── sql/
│   ├── 00_setup.sql           # staging schema and source data
│   ├── 01_warehouse.sql       # star schema DDL
│   ├── 02_cafe_scd_load.sql   # nightly SCD load (3 nights)
│   ├── 03_fact_load.sql       # dim_product + fact load with date-range lookup
│   ├── 04_checks.sql          # data-quality checks
│   └── 05_reports.sql         # as-it-was / as-it-is-today reports
└── README.md
```

## How to run

Requires PostgreSQL (built and tested on PostgreSQL 18) and `psql`.

```bash
createdb irk_valley
psql -d irk_valley -f sql/00_setup.sql
psql -d irk_valley -f sql/01_warehouse.sql
psql -d irk_valley -f sql/02_cafe_scd_load.sql
psql -d irk_valley -f sql/03_fact_load.sql
psql -d irk_valley -f sql/04_checks.sql
psql -d irk_valley -f sql/05_reports.sql
```

Run the files in order. The fact table references café surrogate keys, so if the dimension is rebuilt, the fact load must be rerun.

## Data-quality checks

| Check | Rule | Result |
|---|---|---|
| No gaps or overlaps | Each version's `valid_to` equals the next version's `valid_from` (via `LEAD`) | 0 rows, PASS |
| One current row per café | `GROUP BY cafe_code HAVING COUNT(*) > 1` on current rows | 0 rows, PASS |
| Every café has a current row | Distinct cafés = current rows (5 = 5) | PASS |
| Type 0 preserved | C04's `date_opened` still matches its first load (2024-08-20) | PASS |
| Reconciliation | Staging vs fact: row count and revenue (11 rows, £344.50) | PASS |

## Key findings

Café C02 (Grind House) moved from South to North on 2 March 2026. The two regional views differ accordingly:

| Region | As it was | As it is today |
|---|---|---|
| North | £261.00 | £298.50 |
| South | £57.50 | £20.00 |
| East | £26.00 | £26.00 |
| **Total** | **£344.50** | **£344.50** |

The £37.50 difference is C02's 1 March order. It stays under South in the historical view and moves to North in the current view, and the overall total is unchanged in both. Grind House is the top café by revenue (£132.50, split £37.50 South / £95.00 North across its two versions).

## Design decisions

- **Surrogate keys on dimensions**: a café needs one row per version, so `cafe_code` can't be the primary key.
- **`9999-12-31` for open versions instead of NULL**: keeps the date-range lookup a simple comparison with no NULL handling.
- **Half-open date ranges**: the old version's end date equals the new version's start date, so every date belongs to exactly one version.
- **Transactions per nightly load**: if any step fails, the whole night rolls back and the dimension is never left half-updated.
- **Type 6 alongside Type 2**: supports both "as it was" and "as it is today" reports from one table, with no extra joins.

## Limitations

- `order_date` is stored on the fact table instead of in a `dim_date` dimension, a deliberate simplification for this scope.
- The nightly date is edited by hand in the load script and not passed in as a parameter.
- The dataset is small and fictional, and is meant to demonstrate the modelling and load logic.

## Future improvements

- Add a `dim_date` dimension for calendar reporting (week, month, bank holidays).
- Parameterise the load date and schedule the nightly run with an orchestrator.
- Make the fact load incremental, loading only new order dates each night.
- Add a UNIQUE constraint on (`cafe_code`, `valid_from`) in `dim_cafe`.
