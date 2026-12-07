-- Total billed in the fact table has to tie back to the raw invoice extract.
-- Returns a row (fails) if the two are off by more than a cent.

with raw_total as (
    select sum(line_amount) as amount from {{ ref('stg_invoice_lines') }}
),

fct_total as (
    select sum(line_amount) as amount from {{ ref('fct_invoice_lines') }}
)

select
    r.amount as raw_amount,
    f.amount as fct_amount
from raw_total r
cross join fct_total f
where abs(r.amount - f.amount) > 0.01
