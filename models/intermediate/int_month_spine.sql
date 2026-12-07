-- One row per month covering the full invoice history, so months with
-- no billing show up as zero spend instead of disappearing.

with bounds as (
    select
        min(service_month) as first_month,
        max(service_month) as last_month
    from {{ ref('stg_invoice_lines') }}
)

select
    cast(month_start as date) as month_start
from bounds,
    generate_series(first_month, last_month, interval 1 month) as t(month_start)
