select
    vendor_id,
    trim(vendor_name)    as vendor_name,
    primary_category_id
from {{ ref('vendors') }}
