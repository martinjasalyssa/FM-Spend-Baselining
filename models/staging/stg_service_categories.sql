select
    category_id,
    category_name,
    category_group,
    default_rate_type
from {{ ref('service_categories') }}
