-- This is a staging model to clean, cast, and deduplicate the raw NYC 311 data

WITH raw_data AS (
    SELECT * FROM {{ source('nyc_311_raw', '311_service_requests_raw') }}
),

deduplicated_data AS (
    SELECT 
        *,
        -- Row number to identify duplicates based on the primary key
        ROW_NUMBER() OVER (PARTITION BY unique_key ORDER BY created_date DESC) as row_num
    FROM raw_data
)

SELECT
    -- 1. IDs & Keys
    CAST(unique_key AS STRING) AS request_id,
    
    -- 2. Dates & Timestamps
    CAST(created_date AS TIMESTAMP) AS created_at,
    CAST(closed_date AS TIMESTAMP) AS closed_at,
    
    -- 3. Categorical Columns
    LOWER(agency) AS agency_code,
    agency_name,
    complaint_type,
    descriptor AS complaint_descriptor,
    LOWER(status) AS request_status,
    
    -- 4. Location Columns
    UPPER(borough) AS borough,
    city,
    incident_zip AS zip_code,
    CAST(latitude AS FLOAT64) AS latitude,
    CAST(longitude AS FLOAT64) AS longitude

FROM deduplicated_data
-- Filter out duplicates, only keeping the first instance (row_num = 1)
WHERE row_num = 1