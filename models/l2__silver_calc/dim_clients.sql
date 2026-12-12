-- DIM_CLIENTS: Customer Dimension
-- Purpose: Semantic layer - provides a clean, reusable customer dimension
-- Following dbt semantic layer documentation on dimensions definition
-- Ref: https://docs.getdbt.com/docs/build/dimensions

with clients as (
    select
        cliente_id,
        azienda_id,
        nome_cliente,
        cognome_cliente,
        email_cliente,
        indirizzo_paese as country,
        indirizzo_citta as city,
        tipologia_cliente as segment,
        file_loading_dtm,
        {{ dbt_utils.generate_surrogate_key(['cliente_id', 'azienda_id']) }} as dim_client_key
    from {{ ref('client_details__l1__bronze') }}
    qualify row_number() over (
        partition by azienda_id, cliente_id
        order by file_loading_dtm desc, nome_file_origine desc
    ) = 1
),

final as (
    select
        dim_client_key,
        cliente_id,
        azienda_id,
        nome_cliente,
        cognome_cliente,
        email_cliente,
        country,
        city,
        segment,
        file_loading_dtm,
        current_timestamp() as _dbt_load_ts
    from clients
)

select * from final
