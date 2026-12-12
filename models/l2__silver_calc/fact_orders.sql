with orders as (
    select * from {{ ref('order_details__l1__bronze') }}
    qualify row_number() over (
        partition by azienda_id, ordine_id, riga_id
        order by file_loading_dtm desc, nome_file_origine desc
    ) = 1
),

clients as (
    select * from {{ ref('client_details__l1__bronze') }}
    qualify row_number() over (
        partition by azienda_id, ordine_id
        order by file_loading_dtm desc, nome_file_origine desc
    ) = 1
),

payments as (
    select * from {{ ref('payment_details__l1__bronze') }}
    qualify row_number() over (
        partition by azienda_id, ordine_id, transazione_id
        order by file_loading_dtm desc, nome_file_origine desc
    ) = 1
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['o.azienda_id', 'o.ordine_id', 'o.riga_id']) }} as fact_order_key,
        o.azienda_id,
        o.ordine_id,
        o.riga_id,
        c.cliente_id,
        cast(c.file_loading_dtm as date) as order_date,
        o.prezzo_unitario as unit_price,
        o.quantita as quantity,
        o.sconto_applicato as discount_rate,
        (o.prezzo_unitario * o.quantita) as line_revenue_gross,
        ((o.prezzo_unitario * o.quantita) * (1 - coalesce(o.sconto_applicato, 0))) as line_revenue_net,
        c.tipologia_cliente as customer_segment,
        c.indirizzo_paese as country,
        c.indirizzo_citta as city,
        p.stato_pagamento as payment_status,
        p.metodo_pagamento as payment_method,
        p.circuito as payment_circuit,
        p.importo_pagato as payment_amount,
        o.nome_file_origine,
        o.file_loading_dtm as _source_load_dtm,
        current_timestamp() as _dbt_load_ts
    from orders o
    left join clients c
        on o.azienda_id = c.azienda_id
        and o.ordine_id = c.ordine_id
    left join payments p
        on o.azienda_id = p.azienda_id
        and o.ordine_id = p.ordine_id
)

select * from final
