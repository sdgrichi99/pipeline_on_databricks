{{
    config(
        materialized='incremental',
        incremental_strategy='delete+insert',
        on_schema_change='ignore',
        unique_key=['dbt_incremental_key', 'dbt_valid_from_datetime'],
        incremental_business_key=['azienda_id', 'prodotto_id'],
        valid_from_datetime='data_aggiornamento',
        ingestion_datetime='file_loading_dtm',
        dedup_tiebreaker='nome_file_origine desc, ordine_id desc, riga_id desc'
    )
}}

{{ scd_type2(ref('int__product_details__l1__bronze')) }}
