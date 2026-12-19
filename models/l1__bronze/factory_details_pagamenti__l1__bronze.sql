with raw_source as (

    select *
    from {{ source('landing', 'factory_details_pagamenti') }}

),

final as (

    select
        nome_file_origine,
        file_loading_dtm,
        id_azienda,
        ordine_id,
        transazione_id,
        circuito,
        importo_pagato,
        metodo_pagamento,
        stato_pagamento

    from raw_source

)

select * from final
