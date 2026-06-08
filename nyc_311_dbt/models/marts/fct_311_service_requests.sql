{{ config(
    materialized='table'
) }}

with staging_data as (
    select *
    from {{ ref('stg_311_service_requests') }}
    /* 
       Note: Incremental logic is commented out because BigQuery Sandbox (Free Tier) 
       does not allow DML operations (MERGE/INSERT) without enabling a Billing Account.
       
       {% if is_incremental() %}
       where created_at > (select max(created_at) from {{ this }})
       {% endif %}
    */
),

agencies as (
    select * from {{ ref('dim_agencies') }}
),

locations as (
    select * from {{ ref('dim_locations') }}
)

select
    s.request_id,
    s.created_at,
    s.closed_at,
    s.complaint_type,
    s.request_status,
    
    -- Foreign keys to connect with dimension tables
    md5(s.agency_code) as agency_key,
    md5(concat(coalesce(s.zip_code, ''), '-', coalesce(s.borough, ''))) as location_key,
    
    -- Calculated metrics
    timestamp_diff(s.closed_at, s.created_at, day) as resolution_time_days

from staging_data s
left join agencies a on md5(s.agency_code) = a.agency_key
left join locations l on md5(concat(coalesce(s.zip_code, ''), '-', coalesce(s.borough, ''))) = l.location_key