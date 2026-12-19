{% macro calc_validity_end_dtm(valid_from, temp_key) -%}
    coalesce(
        dateadd(second, -1, lead({{ valid_from }}) over (
            partition by {{ temp_key | join(', ') }} order by {{ valid_from }}
        )),
        cast('2999-12-31' as timestamp)
    )
{%- endmacro %}
