with raw_source as (

    select *
    from {{ source('landing', 'factory_details_ordini') }}

),

final as (

    select
        nome_file_origine,
        file_loading_dtm,
        id_azienda,
        ordine_id,
        canale_vendita,
        data_ordine,
        importo_totale,
        valuta

    from raw_source

)

select * from final
