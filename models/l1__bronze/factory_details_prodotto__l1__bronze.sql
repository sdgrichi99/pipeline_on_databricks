with raw_source as (

    select *
    from {{ source('landing', 'factory_details_prodotto') }}

),

final as (

    select
        nome_file_origine,
        file_loading_dtm,
        id_azienda,
        ordine_id,
        riga_id,
        prodotto_id,
        settore_id,
        categoria,
        nome_prodotto,
        nome_settore,
        responsabile_settore

    from raw_source

)

select * from final
