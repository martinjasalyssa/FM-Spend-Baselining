select
    v.vendor_id,
    v.vendor_name,
    v.primary_category_id,
    sc.category_name as primary_category_name
from {{ ref('stg_vendors') }} v
left join {{ ref('stg_service_categories') }} sc
    on v.primary_category_id = sc.category_id
