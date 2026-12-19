{%- test primary_key_check(model, primary_key_list=[]) -%}

    select
        {{ primary_key_list | join (',') }},
        count(*) as num_rows
    from {{ model }}
    group by all
    having count(*) > 1
    order by 2 desc

{%- endtest -%}

