-- Site x service category x month. Every combination that has ever been
-- billed gets a row for every month so zero-spend months are counted.

with lines as (
    select * from {{ ref('fct_invoice_lines') }}
),

site_categories as (
    select distinct client_id, site_id, category_id
    from lines
),

grid as (
    select
        sc.client_id,
        sc.site_id,
        sc.category_id,
        m.month_start as service_month
    from site_categories sc
    cross join {{ ref('int_month_spine') }} m
),

monthly as (
    select
        site_id,
        category_id,
        service_month,
        count(*)                 as line_count,
        sum(line_amount)         as billed_amount,
        sum(validated_amount)    as validated_amount,
        sum(recoverable_amount)  as recoverable_amount
    from lines
    group by 1, 2, 3
)

select
    g.client_id,
    g.site_id,
    g.category_id,
    g.service_month,
    coalesce(m.line_count, 0)          as line_count,
    coalesce(m.billed_amount, 0)       as billed_amount,
    coalesce(m.validated_amount, 0)    as validated_amount,
    coalesce(m.recoverable_amount, 0)  as recoverable_amount
from grid g
left join monthly m
    on  g.site_id       = m.site_id
    and g.category_id   = m.category_id
    and g.service_month = m.service_month
