select
    site_id,
    client_id,
    trim(site_name)     as site_name,
    city,
    upper(state)        as state,
    region,
    square_feet,
    site_type
from {{ ref('sites') }}
