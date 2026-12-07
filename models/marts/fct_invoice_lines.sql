select
    p.*,
    sc.category_name,
    sc.category_group,
    exception_type <> 'none' as has_exception
from {{ ref('int_invoice_lines_priced') }} p
left join {{ ref('stg_service_categories') }} sc
    on p.category_id = sc.category_id
