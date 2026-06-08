{{ config(
    materialized='table'
) }}

with staging_data as (
    select distinct
        agency_code,
        agency_name
    from {{ ref('stg_311_service_requests') }}
    where agency_code is not null
)

select
    -- Generate a unique surrogate key for each agency using MD5
    md5(agency_code) as agency_key,
    agency_code,
    agency_name
from staging_data