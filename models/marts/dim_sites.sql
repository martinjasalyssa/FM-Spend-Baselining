select
    s.site_id,
    s.site_name,
    s.client_id,
    c.client_name,
    c.industry,
    s.city,
    s.state,
    s.region,
    s.site_type,
    s.square_feet
from {{ ref('stg_sites') }} s
left join {{ ref('stg_clients') }} c
    on s.client_id = c.client_id
