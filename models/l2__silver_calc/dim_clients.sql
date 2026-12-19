{{
    config(
        materialized='incremental',
        incremental_strategy='delete+insert',
        on_schema_change='fail',
        unique_key='dim_client_key'
    )
}}

-- DIM_CLIENTS: storico SCD2 dell'anagrafica clienti.
-- Versioni consecutive con lo stesso status_key diventano una sola riga (quella con valid_from minore).

with clients as (
    select * from {{ ref('client_details_hist__l1__bronze') }}
),

history as (
    select
        cliente_id,
        azienda_id,
        nome_cliente,
        cognome_cliente,
        email_cliente,
        indirizzo_paese as country,
        indirizzo_citta as city,
        tipologia_cliente as segment,
        dbt_valid_from_datetime as valid_from,
        {{ dbt_utils.generate_surrogate_key(['azienda_id', 'cliente_id']) }} as temp_key,
        {{ dbt_utils.generate_surrogate_key([
            'nome_cliente', 'cognome_cliente', 'indirizzo_paese', 'indirizzo_citta', 'tipologia_cliente', 'email_cliente'
        ]) }} as status_key
    from clients
    {% if is_incremental() %}
        where dbt_inserted_datetime > (select max(_dbt_load_ts) from {{ this }})
    {% endif %}
),

merging_hist as (
    {% if is_incremental() %}
        select
            {{ dbt_utils.star(from=this, except=['dim_client_key', 'valid_to', '_dbt_load_ts']) }},
            {{ dbt_utils.generate_surrogate_key(['azienda_id', 'cliente_id']) }} as temp_key,
            {{ dbt_utils.generate_surrogate_key([
                'nome_cliente', 'cognome_cliente', 'country', 'city', 'segment', 'email_cliente'
        ]) }} as status_key
        from {{ this }} as src
        where exists
            (select 1 
            from history
            where history.temp_key = {{ dbt_utils.generate_surrogate_key(['src.azienda_id', 'src.cliente_id']) }})

        union all

        select * from history

    {% else %}

        select * from history

    {% endif %}
),

calculating_rn_diff as (
    select
        *,
        row_number() over (partition by temp_key order by valid_from)
            - row_number() over (partition by temp_key, status_key order by valid_from) as rn_diff
    from merging_hist
),

grouping_result as (
    select
        cliente_id,
        azienda_id,
        nome_cliente,
        cognome_cliente,
        email_cliente,
        country,
        city,
        segment,
        temp_key,
        status_key,
        rn_diff,
        min(valid_from) as valid_from
    from calculating_rn_diff
    group by all
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['azienda_id', 'cliente_id', 'valid_from']) }} as dim_client_key,
        cliente_id,
        azienda_id,
        nome_cliente,
        cognome_cliente,
        email_cliente,
        country,
        city,
        segment,
        valid_from,
        {{ calc_validity_end_dtm('valid_from', ['temp_key']) }} as valid_to,
        current_timestamp() as _dbt_load_ts
    from grouping_result
)

select * from final
