select
    contract_id,
    client_id,
    site_id,
    vendor_id,
    category_id,
    lower(rate_type)        as rate_type,
    contracted_rate,
    effective_start_date,
    effective_end_date
from {{ ref('contract_rates') }}
