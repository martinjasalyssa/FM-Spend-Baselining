-- Monthly rollup has to equal the line level detail.

with lines as (
    select sum(validated_amount) as amount from {{ ref('fct_invoice_lines') }}
),

monthly as (
    select sum(validated_amount) as amount from {{ ref('fct_monthly_spend') }}
)

select *
from lines
cross join monthly
where abs(lines.amount - monthly.amount) > 0.01
