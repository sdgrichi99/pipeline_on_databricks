with raw_source as (

    select *
    from {{ source('landing', 'factory_details_root_summaries') }}

),

final as (

    select
        nome_file_origine,
        file_loading_dtm,
        id_azienda,
        azienda,
        estrazione_timestamp

    from raw_source

)

select * from final
