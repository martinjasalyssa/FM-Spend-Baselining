select
    invoice_line_id,
    invoice_id,
    invoice_date,
    date_trunc('month', service_month)::date as service_month,
    client_id,
    site_id,
    vendor_id,
    category_id,
    lower(rate_type)                         as rate_type,
    quantity,
    billed_rate,
    line_amount
from {{ ref('invoice_lines') }}
