{{ config(materialized='metric_view') }}

version: 1.1
comment: Ricavi, unità e ordini per riga d'ordine. Replica il semantic layer dbt (fact_orders.yml), esclusi revenue_month_to_date e order_to_discounted_order_30d (non esprimibili qui); le metriche su time spine sono in mv_orders_daily.
source: {{ ref('fact_orders') }}
{#la source non accetta un alias#}

joins:
  - name: customer
    source: {{ ref('dim_clients') }}
    on: >-
      source.cliente_id = customer.cliente_id
      and source.azienda_id = customer.azienda_id
      and source.order_date >= cast(customer.valid_from as date)
      and source.order_date < cast(dateadd(second, 1, customer.valid_to) as date)

dimensions:
  - name: order_date
    expr: order_date
    display_name: Data ordine
    comment: Data dell'ordine (data_ordine)
  - name: order_month
    expr: date_trunc('MONTH', order_date)
    display_name: Mese
  - name: order_year
    expr: date_trunc('YEAR', order_date)
    display_name: Anno
  - name: payment_status
    expr: payment_status
    display_name: Stato pagamento
  - name: payment_method
    expr: payment_method
    display_name: Metodo pagamento
  - name: customer_segment
    expr: customer.segment
    display_name: Segmento cliente
  - name: customer_country
    expr: customer.country
    display_name: Paese cliente
  - name: customer_city
    expr: customer.city
    display_name: Città cliente
  - name: is_discounted
    expr: discount_rate > 0
    display_name: Riga scontata
  - name: line_type
    expr: |-
      case
        when discount_rate > 0 and line_revenue_gross >= 1000 then 'Grande scontata'
        when discount_rate > 0 then 'Piccola scontata'
        when line_revenue_gross >= 1000 then 'Grande a prezzo pieno'
        else 'Piccola a prezzo pieno'
      end
    display_name: Tipo di riga

measures:
  - name: total_revenue
    expr: sum(line_revenue_net)
    display_name: Ricavo netto
    comment: Ricavo netto totale
  - name: total_quantity
    expr: sum(quantity)
    display_name: Unità vendute
  - name: total_orders
    expr: count(distinct ordine_id)
    display_name: Ordini
    comment: Numero di ordini distinti
  - name: discounted_orders
    expr: count(distinct case when discount_rate > 0 then ordine_id end)
    display_name: Ordini scontati
    comment: Ordini con almeno una riga scontata
  - name: average_order_value
    expr: sum(line_revenue_net) / nullif(count(distinct ordine_id), 0)
    display_name: Valore medio ordine
    comment: Ricavo netto diviso numero di ordini distinti
  - name: discounted_revenue_share
    expr: sum(line_revenue_net) filter (where discount_rate > 0) / nullif(sum(line_revenue_net), 0)
    display_name: Quota ricavo scontato
    comment: Quota del ricavo netto venduta con sconto
  - name: revenue_all_time
    expr: sum(line_revenue_net)
    display_name: Ricavo progressivo
    comment: Ricavo netto progressivo dall'inizio
    window:
      - order: order_date
        range: cumulative
        semiadditive: last
  - name: revenue_prev_6_days
    expr: sum(line_revenue_net)
    display_name: Ricavo 6 giorni precedenti
    comment: Ricavo netto dei 6 giorni precedenti, giorno corrente escluso (serve a revenue_last_7_days)
    window:
      - order: order_date
        range: trailing 6 day
        semiadditive: last
  - name: revenue_last_7_days
    expr: coalesce(measure(revenue_prev_6_days), 0) + coalesce(sum(line_revenue_net), 0)
    display_name: Ricavo ultimi 7 giorni
    comment: Ricavo netto del giorno e dei 6 precedenti, come in MetricFlow
