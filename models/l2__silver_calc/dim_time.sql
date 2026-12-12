-- Calendario completo: un giorno per riga, dalla prima all'ultima data di caricamento
with clients as (
    select * from {{ ref('client_details__l1__bronze') }}
),

orders as (
    select * from {{ ref('order_details__l1__bronze') }}
),

payments as (
    select * from {{ ref('payment_details__l1__bronze') }}
),

load_dates as (
    select cast(file_loading_dtm as date) as load_date from clients
    union all
    select cast(file_loading_dtm as date) as load_date from orders
    union all
    select cast(file_loading_dtm as date) as load_date from payments
),

date_spine as (
    select explode(sequence(min(load_date), max(load_date), interval 1 day)) as date_key
    from load_dates
),

final as (
    select
        date_key,
        year(date_key) as year,
        quarter(date_key) as quarter,
        month(date_key) as month,
        weekofyear(date_key) as week_of_year,
        dayofmonth(date_key) as day_of_month,
        dayofweek(date_key) as day_of_week,
        date_format(date_key, 'EEEE') as day_name,
        case
            when dayofweek(date_key) in (1, 7) then 'Weekend'
            else 'Weekday'
        end as day_type,
        concat('Q', quarter(date_key)) as quarter_name,
        current_timestamp() as _dbt_load_ts
    from date_spine
)

select * from final
