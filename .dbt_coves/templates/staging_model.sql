with raw_source as (

    select *
    from {% raw %}{{{% endraw %} source('{{ source.name }}', '{{ source.table }}') {% raw %}}}{% endraw %}

),

final as (

    select
{%- for col in columns %}
        {{ col['name'] if col['name'] == col['id'] else '`' ~ col['name'] ~ '`' }}{% if not loop.last %},{% endif %}
{%- endfor %}

    from raw_source

)

select * from final
