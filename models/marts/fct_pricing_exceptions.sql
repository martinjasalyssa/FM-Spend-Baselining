-- Review queue for AP / vendor management: one row per flagged line.

select
    l.invoice_line_id,
    l.invoice_id,
    l.invoice_date,
    l.service_month,
    s.client_name,
    s.site_name,
    v.vendor_name,
    l.category_name,
    l.exception_type,
    l.quantity,
    l.billed_rate,
    l.contracted_rate,
    l.line_amount,
    l.expected_amount,
    l.recoverable_amount,
    {{ variance_pct('l.billed_rate', 'l.contracted_rate') }} as rate_variance_pct
from {{ ref('fct_invoice_lines') }} l
left join {{ ref('dim_sites') }} s   on l.site_id = s.site_id
left join {{ ref('dim_vendors') }} v on l.vendor_id = v.vendor_id
where l.has_exception
