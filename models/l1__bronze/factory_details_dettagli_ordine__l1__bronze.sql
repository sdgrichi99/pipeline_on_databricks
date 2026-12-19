with raw_source as (

    select *
    from {{ source('landing', 'factory_details_dettagli_ordine') }}

),

final as (

    select
        nome_file_origine,
        file_loading_dtm,
        id_azienda,
        ordine_id,
        riga_id,
        prezzo_unitario,
        quantita,
        sconto_applicato

    from raw_source

)

select * from final
