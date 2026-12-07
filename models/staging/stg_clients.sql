select
    client_id,
    trim(client_name) as client_name,
    industry
from {{ ref('clients') }}
