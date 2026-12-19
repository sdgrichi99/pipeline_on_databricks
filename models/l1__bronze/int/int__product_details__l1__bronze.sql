{{ config(materialized='view') }}

-- Copia 1:1 della sorgente, con le sole rinomine
with source_data as (
    select * from {{ source('loading_data', 'factory_details_prodotto')}}
),

final as (
    select
        id_azienda as azienda_id,
        ordine_id,
        riga_id,
        prodotto_id,
        nome_prodotto,
        categoria,
        settore_id,
        nome_settore,
        responsabile_settore,
        cast(data_aggiornamento as timestamp) as data_aggiornamento,
        nome_file_origine,
        file_loading_dtm
    from source_data
)
select * from final
