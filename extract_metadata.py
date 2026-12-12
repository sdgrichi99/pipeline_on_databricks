#!/usr/bin/env python3
"""
Extract column comments from Databricks Unity Catalog and create metadata.csv
for dbt-coves to use with --metadata metadata.csv in modo da creare file yml 
che includa i commenti presenti in unit catalog
"""

import os
import csv
from databricks.sql import connect

def extract_metadata():
    """Extract metadata from Databricks and save to CSV."""

    # Read environment variables
    host = os.getenv('DATABRICKS_HOST')
    token = os.getenv('DATABRICKS_TOKEN')
    http_path = os.getenv('DATABRICKS_HTTP_PATH')

    if not all([host, token, http_path]):
        raise ValueError("Missing required environment variables: DATABRICKS_HOST, DATABRICKS_TOKEN, DATABRICKS_HTTP_PATH")

    # Connect to Databricks
    print("Connecting to Databricks...")
    connection = connect(
        server_hostname=host.replace('https://', '').rstrip('/'),
        http_path=http_path,
        auth_type="pat",
        token=token
    )

    try:
        cursor = connection.cursor()

        # Query to extract column comments from all schemas
        query = """
        SELECT
            TABLE_CATALOG as database,
            TABLE_SCHEMA as schema,
            TABLE_NAME as relation,
            COLUMN_NAME as column,
            NULL as key,
            DATA_TYPE as type,
            COMMENT as description
        FROM information_schema.columns
        WHERE TABLE_SCHEMA IN ('dev_carotenutor', 'bronze')
        AND COMMENT IS NOT NULL
        ORDER BY TABLE_SCHEMA, TABLE_NAME, ORDINAL_POSITION
        """

        print("Executing query...")
        cursor.execute(query)
        rows = cursor.fetchall()

        # Get column names
        columns = [desc[0] for desc in cursor.description]

        # Write to CSV
        csv_file = "metadata.csv"
        print(f"Writing {len(rows)} rows to {csv_file}...")

        with open(csv_file, 'w', newline='', encoding='utf-8') as f:
            writer = csv.writer(f)
            writer.writerow(columns)
            writer.writerows(rows)

        print(f"Successfully created {csv_file} with {len(rows)} entries")
        print(f"\nUsage: dbt-coves generate properties --metadata {csv_file}")

    finally:
        connection.close()

if __name__ == "__main__":
    extract_metadata()
