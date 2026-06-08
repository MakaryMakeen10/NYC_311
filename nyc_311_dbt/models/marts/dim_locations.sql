{{ config(
    materialized='table'
) }}

with staging_data as (
    select distinct
        zip_code,
        borough,
        city
    from {{ ref('stg_311_service_requests') }}
    -- Ensure we only capture records that have basic location details
    where zip_code is not null or borough is not null
)

select
    -- Generate a unique surrogate key for each location combination using MD5
    md5(concat(coalesce(zip_code, ''), '-', coalesce(borough, ''))) as location_key,
    zip_code,
    borough,
    city
from staging_data