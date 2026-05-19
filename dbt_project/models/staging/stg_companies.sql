with source as (
    select * from {{ source('postgres_raw', 'raw_companies') }}
)

select
    cast(public_api_key as varchar) as company_id,
    cast(industry_back as varchar) as company_industry,
    cast(hq_country as varchar) as company_headquarters_country
from source
