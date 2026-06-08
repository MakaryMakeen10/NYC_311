import os
import pandas as pd
import requests
from google.cloud import bigquery
from google.oauth2 import service_account

# 1. Setup Google Cloud Credentials
credentials_path = "google_credentials.json"
credentials = service_account.Credentials.from_service_account_file(
    credentials_path
)

# 2. Initialize BigQuery Client
client = bigquery.Client(credentials=credentials, project=credentials.project_id)
target_table = f"{client.project}.nyc_311_raw.311_service_requests_raw"

# 3. API Pagination Settings to fetch 1,000,000 rows
base_url = "https://data.cityofnewyork.us/resource/erm2-nwe9.json"
limit_per_request = 50000  
total_records_needed = 1000000
all_data = []

print("Starting data ingestion from NYC Open Data API...")

offset = 0
while offset < total_records_needed:
    url = f"{base_url}?$limit={limit_per_request}&$offset={offset}"
    try:
        response = requests.get(url)
        if response.status_code == 200:
            chunk_data = response.json()
            if not chunk_data:
                break
            all_data.extend(chunk_data)
            offset += len(chunk_data)
            print(f"Fetched {offset:,} / {total_records_needed:,} rows...")
        else:
            print(f"Failed to fetch data at offset {offset}. Status Code: {response.status_code}")
            break
    except Exception as e:
        print(f"Error during API call: {e}")
        break

# 4. Convert to DataFrame
print("\nConverting collected data into a DataFrame...")
df = pd.DataFrame(all_data)

#  5. FIX: Clean column names for BigQuery Compliance
print("Cleaning column names for BigQuery...")
# Drop columns that start with special characters like ':' or '@'
bad_columns = [col for col in df.columns if col.startswith(':') or col.startswith('@')]
df.drop(columns=bad_columns, inplace=True, errors='ignore')

# Standardize remaining column names (remove spaces or dots if any)
df.columns = df.columns.str.replace('[^a-zA-Z0-9_]', '_', regex=True)

print(f"Total rows to upload: {len(df):,}")

# 6. Load Data into Google BigQuery
print(f"Uploading data to BigQuery table: {target_table}...")
try:
    job_config = bigquery.LoadJobConfig(
        write_disposition="WRITE_TRUNCATE",
    )
    job = client.load_table_from_dataframe(df, target_table, job_config=job_config)
    job.result()  # Wait for upload to finish
    print(f" SUCCESS! Successfully loaded {len(df):,} rows into BigQuery!")
except Exception as e:
    print(f" Failed to upload data to BigQuery: {e}")