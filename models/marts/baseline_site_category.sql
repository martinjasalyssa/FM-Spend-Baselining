-- Trailing 12 month baseline per site and service category, built on
-- validated spend (duplicates and overbilling removed).

{% set baseline_end = var('baseline_end_month') %}

with spend as (
    select *
    from {{ ref('fct_monthly_spend') }}
    where service_month >  date '{{ baseline_end }}' - interval 12 month
      and service_month <= date '{{ baseline_end }}'
),

agg as (
    select
        client_id,
        site_id,
        category_id,
        count(*)                                    as months_in_window,
        count(case when validated_amount > 0 then 1 end) as months_with_spend,
        sum(validated_amount)                       as baseline_annual_spend,
        avg(validated_amount)                       as baseline_monthly_avg,
        stddev_samp(validated_amount)               as baseline_monthly_stddev,
        sum(billed_amount)                          as billed_annual_spend,
        sum(recoverable_amount)                     as recoverable_in_baseline
    from spend
    group by 1, 2, 3
)

select
    a.client_id,
    a.site_id,
    a.category_id,
    sc.category_name,
    sc.category_group,
    date '{{ baseline_end }}' - interval 11 month   as baseline_start_month,
    date '{{ baseline_end }}'                       as baseline_end_month,
    a.months_in_window,
    a.months_with_spend,
    round(a.baseline_annual_spend, 2)               as baseline_annual_spend,
    round(a.baseline_monthly_avg, 2)                as baseline_monthly_avg,
    round(a.baseline_monthly_stddev, 2)             as baseline_monthly_stddev,
    round({{ safe_divide('a.baseline_monthly_stddev', 'a.baseline_monthly_avg') }}, 4)
                                                    as coefficient_of_variation,
    round({{ safe_divide('a.baseline_annual_spend', 's.square_feet') }}, 4)
                                                    as baseline_cost_per_sqft,
    round(a.billed_annual_spend, 2)                 as billed_annual_spend,
    round(a.recoverable_in_baseline, 2)             as recoverable_in_baseline
from agg a
left join {{ ref('stg_sites') }} s
    on a.site_id = s.site_id
left join {{ ref('stg_service_categories') }} sc
    on a.category_id = sc.category_id
