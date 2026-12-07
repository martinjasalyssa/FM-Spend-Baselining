-- Year to date spend by site vs the same months of the baseline year,
-- plus the dollars sitting in the exception queue.

{% set baseline_end = var('baseline_end_month') %}

with ytd as (
    select
        site_id,
        count(distinct service_month)   as months_ytd,
        sum(actual_amount)              as ytd_actual,
        sum(same_month_baseline_year)   as ytd_baseline_same_months,
        count(case when is_flagged then 1 end) as flagged_site_category_months
    from {{ ref('rpt_spend_vs_baseline') }}
    group by 1
),

exceptions as (
    select
        site_id,
        count(*)                 as exception_lines,
        sum(recoverable_amount)  as recoverable_amount
    from {{ ref('fct_invoice_lines') }}
    where has_exception
      and service_month > date '{{ baseline_end }}'
    group by 1
)

select
    s.client_name,
    s.site_id,
    s.site_name,
    s.site_type,
    s.square_feet,
    y.months_ytd,
    round(y.ytd_actual, 2)                                      as ytd_actual,
    round(y.ytd_baseline_same_months, 2)                        as ytd_baseline_same_months,
    round(y.ytd_actual - y.ytd_baseline_same_months, 2)         as ytd_variance,
    {{ variance_pct('y.ytd_actual', 'y.ytd_baseline_same_months') }} as ytd_variance_pct,
    round({{ safe_divide('y.ytd_actual', 's.square_feet') }}, 4) as ytd_cost_per_sqft,
    y.flagged_site_category_months,
    coalesce(e.exception_lines, 0)                              as exception_lines,
    round(coalesce(e.recoverable_amount, 0), 2)                 as recoverable_amount
from {{ ref('dim_sites') }} s
inner join ytd y        on s.site_id = y.site_id
left join exceptions e  on s.site_id = e.site_id
