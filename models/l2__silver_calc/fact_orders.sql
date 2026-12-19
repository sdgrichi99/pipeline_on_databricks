with orders as (
    select *, id_azienda as azienda_id from {{ ref('factory_details_dettagli_ordine__l1__bronze') }}
    qualify row_number() over (
        partition by id_azienda, ordine_id, riga_id
        order by file_loading_dtm desc, nome_file_origine desc
    ) = 1
),

order_headers as (
    select *, id_azienda as azienda_id from {{ ref('factory_details_ordini__l1__bronze') }}
    qualify row_number() over (
        partition by id_azienda, ordine_id
        order by file_loading_dtm desc, nome_file_origine desc
    ) = 1
),

clients as (
    select * from {{ ref('int__client_details__l1__bronze') }}
    qualify row_number() over (
        partition by azienda_id, ordine_id
        order by file_loading_dtm desc, nome_file_origine desc
    ) = 1
),

payments_dedup as (
    select *, id_azienda as azienda_id from {{ ref('factory_details_pagamenti__l1__bronze') }}
    qualify row_number() over (
        partition by id_azienda, ordine_id, transazione_id
        order by file_loading_dtm desc, nome_file_origine desc
    ) = 1
),

-- una riga per ordine: evita di moltiplicare le righe d'ordine quando ci sono piu' pagamenti
-- (le righe con transazione_id nullo vengono dagli ordini senza pagamenti)
payments as (
    select
        azienda_id,
        ordine_id,
        case
            when count(transazione_id) = 0 then null
            when count_if(stato_pagamento = 'COMPLETATO') = count(transazione_id) then 'COMPLETATO'
            -- nessun pagamento completato: stato dell'ultimo tentativo (transazione_id piu' alto)
            when count_if(stato_pagamento = 'COMPLETATO') = 0 then max_by(stato_pagamento, transazione_id)
            else 'PARZIALE'
        end as payment_status,
        -- struct crea una tupla del tipo (1/0 transaction_id) max by seleziona quella con tupla maggiore
        max_by(metodo_pagamento, struct(case when stato_pagamento = 'COMPLETATO' then 1 else 0 end, transazione_id)) as payment_method,
        max_by(circuito, struct(case when stato_pagamento = 'COMPLETATO' then 1 else 0 end, transazione_id)) as payment_circuit,
        case
            when count(transazione_id) = 0 then null
            else sum(case when stato_pagamento = 'COMPLETATO' then importo_pagato else 0 end)
        end as payment_amount
    from payments_dedup
    group by azienda_id, ordine_id
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['o.azienda_id', 'o.ordine_id', 'o.riga_id']) }} as fact_order_key,
        o.azienda_id,
        o.ordine_id,
        o.riga_id,
        c.cliente_id,
        cast(h.data_ordine as date) as order_date,
        o.prezzo_unitario as unit_price,
        o.quantita as quantity,
        o.sconto_applicato as discount_rate,
        (o.prezzo_unitario * o.quantita) as line_revenue_gross,
        ((o.prezzo_unitario * o.quantita) * (1 - coalesce(o.sconto_applicato, 0))) as line_revenue_net,
        c.tipologia_cliente as customer_segment,
        c.indirizzo_paese as country,
        c.indirizzo_citta as city,
        p.payment_status,
        p.payment_method,
        p.payment_circuit,
        p.payment_amount,
        o.nome_file_origine,
        o.file_loading_dtm as _source_load_dtm,
        current_timestamp() as _dbt_load_ts
    from orders o
    left join order_headers h
        on o.azienda_id = h.azienda_id
        and o.ordine_id = h.ordine_id
    left join clients c
        on o.azienda_id = c.azienda_id
        and o.ordine_id = c.ordine_id
    left join payments p
        on o.azienda_id = p.azienda_id
        and o.ordine_id = p.ordine_id
)

select * from final
