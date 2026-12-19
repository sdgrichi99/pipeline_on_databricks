{{ config(materialized='metric_view') }}

version: 1.1
comment: Ricavi, unità e ordini per riga d'ordine. Replica il semantic layer dbt.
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
