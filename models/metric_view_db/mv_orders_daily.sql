{{ config(materialized='metric_view') }}

version: 1.1
comment: Ricavo netto sul calendario completo, compresi i giorni senza vendite.
source: |-
  select t.date_key, f.line_revenue_net
  from {{ ref('dim_time') }} t
  left join {{ ref('fact_orders') }} f
    on t.date_key = f.order_date

dimensions:
  - name: date_day
    expr: date_key
    display_name: Giorno

measures:
  - name: total_revenue_daily
    expr: sum(line_revenue_net)
    display_name: Ricavo netto giornaliero
  - name: total_revenue_daily_zero
    expr: coalesce(sum(line_revenue_net), 0)
    display_name: Ricavo netto giornaliero (con zeri)

{#
COMANDO USATO PER TESTARE IL CONFRONTO TRA METRIC VIEW
dbt show --inline "select date_day, measure(total_revenue_daily) as daily, measure(total_revenue_daily_zero) as daily_zero from {{ ref('mv_orders_daily') }} group by all"
#}
