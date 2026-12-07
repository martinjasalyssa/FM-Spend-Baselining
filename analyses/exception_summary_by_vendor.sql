-- Recoverable dollars by vendor and exception type.
-- dbt compile, then run the compiled SQL in target/compiled/.

select
    vendor_name,
    exception_type,
    count(*)                         as lines,
    round(sum(recoverable_amount), 2) as recoverable_amount
from {{ ref('fct_pricing_exceptions') }}
group by 1, 2
order by recoverable_amount desc
