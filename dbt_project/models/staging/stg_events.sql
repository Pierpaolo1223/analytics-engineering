with source as (
    select * from {{ source('postgres_raw', 'raw_events') }}
)

select
    cast(event_id as varchar) as event_id,
    cast(user_id as varchar) as user_id, 
    cast(apikey as varchar) as company_id, 
    cast(type as varchar) as event_type,   
    cast(consent as varchar) as consent_status,
    cast(event_time as timestamp) as event_at,
    cast(rate as numeric) as sampling_rate,
    replace(cast(country as varchar), '"""', '') as event_country,
    case 
        when cast(rate as numeric) > 0 then 1.0 / cast(rate as numeric)
        else 1.0
    end as extrapolated_event_count
from source
