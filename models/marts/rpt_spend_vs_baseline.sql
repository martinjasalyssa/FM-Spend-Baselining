-- Months after the baseline period compared against the baseline monthly
-- average and against the same month in the baseline year.

{% set baseline_end = var('baseline_end_month') %}
{% set threshold = var('variance_threshold_pct') %}

with current_period as (
    select *
    from {{ ref('fct_monthly_spend') }}
    where service_month > date '{{ baseline_end }}'
),

prior_year as (
    select site_id, category_id, service_month, validated_amount
    from {{ ref('fct_monthly_spend') }}
)

select
    c.client_id,
    c.site_id,
    c.category_id,
    b.category_name,
    c.service_month,
    c.validated_amount                                         as actual_amount,
    b.baseline_monthly_avg,
    py.validated_amount                                        as same_month_baseline_year,
    round(c.validated_amount - b.baseline_monthly_avg, 2)      as variance_to_avg,
    {{ variance_pct('c.validated_amount', 'b.baseline_monthly_avg') }}
                                                               as variance_to_avg_pct,
    {{ variance_pct('c.validated_amount', 'py.validated_amount') }}
                                                               as variance_to_prior_year_pct,
    coalesce(
        abs({{ variance_pct('c.validated_amount', 'py.validated_amount') }}) > {{ threshold }}
        and abs(c.validated_amount - py.validated_amount) >= {{ var('min_variance_amount') }},
        false
    )                                                          as is_flagged
from current_period c
left join {{ ref('baseline_site_category') }} b
    on  c.site_id     = b.site_id
    and c.category_id = b.category_id
left join prior_year py
    on  c.site_id     = py.site_id
    and c.category_id = py.category_id
    and py.service_month = c.service_month - interval 12 month
