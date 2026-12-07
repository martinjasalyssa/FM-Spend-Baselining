# Facilities Management Spend Baselining

A dbt project that builds a spend baseline for a commercial real estate facilities management portfolio and validates vendor invoices against contracted rates.

I built this to model the kind of work that comes up when a new client portfolio is onboarded: you need a clean historical baseline before you can measure savings, and you can't trust that baseline until the invoice data has been checked against what was actually contracted. The data here is synthetic, but the logic follows a real month end and baselining workflow.

## What it does

1. Pricing validation. Every invoice line is matched to the contract rate in effect for its service month (2025 term vs 2026 renewal with escalators) and checked for:
   - duplicate billing (same site, vendor, service, month, quantity and amount on more than one invoice)
   - no active contract for the service month
   - billed rate above the contracted rate
   - extension errors (quantity x rate doesn't equal the line amount)

2. Baselining. Validated spend (duplicates and overbilling removed) is rolled up by site, service category and month, with zero filled months, then summarized into a trailing 12 month baseline with monthly average, standard deviation, coefficient of variation and cost per square foot.

3. Variance reporting. Months after the baseline period are compared to the baseline average and to the same month in the baseline year, with flags for variances above a configurable percent and dollar threshold. A site level YTD summary rolls this up next to the open recoverable dollars.

## Results on the sample data

| | |
|---|---|
| Portfolio | 3 clients, 12 sites, 8 service categories, 10 vendors |
| Invoice lines | 1,357 (Jan 2025 to Sep 2026) |
| 2025 baseline (validated) | $9.26M |
| Exceptions flagged | 80 lines |
| Recoverable from vendors | $85.5K |

The two sites with the largest YTD increase over baseline (Bluestone Data Center at +12.0% and Meridian Main Campus at +10.7%) are also the ones carrying the most recoverable dollars, which is where I'd start a vendor review.

## Project structure

```
seeds/                  sample client, site, vendor, contract and invoice data
models/
  staging/              light cleanup and typing, one model per seed
  intermediate/
    int_month_spine                 calendar of service months
    int_invoice_lines_priced        contract matching and exception logic
  marts/
    dim_sites, dim_vendors
    fct_invoice_lines               line level detail with flags and validated amount
    fct_pricing_exceptions          review queue for AP / vendor management
    fct_monthly_spend               site x category x month, zero filled
    baseline_site_category          trailing 12 month baseline
    rpt_spend_vs_baseline           monthly variance vs baseline
    rpt_site_ytd_summary            YTD variance and recoveries by site
macros/                 safe_divide, variance_pct, schema naming
tests/                  custom generic tests and reconciliation checks
analyses/               ad hoc exception summary by vendor
```

## Data quality checks

Along with the standard unique, not null, accepted values and relationship tests, there are reconciliation tests that have to pass for the build to succeed:

- total billed in `fct_invoice_lines` ties to the raw invoice extract
- `fct_monthly_spend` ties to the line level validated amount
- validated spend is never higher than billed spend on any line
- every baseline covers exactly 12 months

## Configuration

Thresholds live in `dbt_project.yml` as vars so they can be changed without touching the SQL:

| Var | Default | Purpose |
|---|---|---|
| `baseline_end_month` | 2025-12-01 | last month of the trailing 12 month baseline |
| `variance_threshold_pct` | 0.10 | variance vs baseline that gets flagged |
| `min_variance_amount` | 500 | ignore variances under this dollar amount |
| `rate_tolerance_pct` | 0.005 | allowed difference between billed and contracted rate |
| `amount_tolerance` | 0.05 | rounding tolerance on line extensions |

Example: `dbt build --vars '{baseline_end_month: 2026-06-01}'`

## Running it

Runs locally on DuckDB, so there's no warehouse to set up.

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

dbt build
dbt docs generate && dbt docs serve
```

`dbt build` loads the seeds, builds every model and runs all tests. The results are written to `fm_spend.duckdb`, which you can query with the DuckDB CLI or any SQL client.

The same build runs in GitHub Actions on every push and pull request.

## Tools

dbt Core, DuckDB, SQL, GitHub Actions
