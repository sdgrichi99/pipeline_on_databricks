{{
    config(
        materialized='incremental',
        incremental_strategy='delete+insert',
        on_schema_change='fail',
        unique_key='dim_product_key'
    )
}}

-- DIM_PRODUCTS: storico SCD2 dell'anagrafica prodotti.
-- Versioni consecutive con lo stesso status_key diventano una sola riga (quella con valid_from minore).

with products as (
    select * from {{ ref('product_details_hist__l1__bronze') }}
),

history as (
    select
        prodotto_id,
        azienda_id,
        nome_prodotto,
        categoria,
        settore_id,
        nome_settore,
        responsabile_settore,
        dbt_valid_from_datetime as valid_from,
        {{ dbt_utils.generate_surrogate_key(['azienda_id', 'prodotto_id']) }} as temp_key,
        {{ dbt_utils.generate_surrogate_key([
            'nome_prodotto', 'categoria', 'settore_id', 'nome_settore', 'responsabile_settore'
        ]) }} as status_key
    from products
    {% if is_incremental() %}
        where dbt_inserted_datetime > (select max(_dbt_load_ts) from {{ this }})
    {% endif %}
),

merging_hist as (
    {% if is_incremental() %}
        select
            {{ dbt_utils.star(from=this, except=['dim_product_key', 'valid_to', '_dbt_load_ts']) }},
            {{ dbt_utils.generate_surrogate_key(['azienda_id', 'prodotto_id']) }} as temp_key,
            {{ dbt_utils.generate_surrogate_key([
                'nome_prodotto', 'categoria', 'settore_id', 'nome_settore', 'responsabile_settore'
            ]) }} as status_key
        from {{ this }} as src
        where exists
            (select 1
            from history
            where history.temp_key = {{ dbt_utils.generate_surrogate_key(['src.azienda_id', 'src.prodotto_id']) }})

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
        prodotto_id,
        azienda_id,
        nome_prodotto,
        categoria,
        settore_id,
        nome_settore,
        responsabile_settore,
        temp_key,
        status_key,
        rn_diff,
        min(valid_from) as valid_from
    from calculating_rn_diff
    group by all
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['azienda_id', 'prodotto_id', 'valid_from']) }} as dim_product_key,
        prodotto_id,
        azienda_id,
        nome_prodotto,
        categoria,
        settore_id,
        nome_settore,
        responsabile_settore,
        valid_from,
        {{ calc_validity_end_dtm('valid_from', ['temp_key']) }} as valid_to,
        current_timestamp() as _dbt_load_ts
    from grouping_result
)

select * from final
