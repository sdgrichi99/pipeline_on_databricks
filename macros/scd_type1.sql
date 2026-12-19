{%- macro scd_type1(source_table, business_key, ingestion_time_col, hash_columns=none, exclude_columns=[]) -%}


{%- if business_key is string -%}
    {%- set business_key = [business_key] -%}
{%- endif -%}

{%- if hash_columns is none -%}
    {%- set skip = [ingestion_time_col | lower] + (business_key | map('lower') | list) + (exclude_columns | map('lower') | list) -%}
    {%- set hash_columns = [] -%}
    {%- if execute -%}
        {%- for c in adapter.get_columns_in_relation(source_table) -%}
            {%- if c.name | lower not in skip -%}
                {%- do hash_columns.append(c.name) -%}
            {%- endif -%}
        {%- endfor -%}
    {%- endif -%}
{%- endif -%}

with new_data as (
    select
        *,
        {% if hash_columns | length > 0 -%}
        {{ dbt_utils.generate_surrogate_key(hash_columns) }}
        {%- else -%}
        cast(null as string)
        {%- endif %} as dbt_hash_key
    from {{ source_table }}
    {% if is_incremental() %}
    where {{ ingestion_time_col }} > (
        select coalesce(max({{ ingestion_time_col }}), cast('1900-01-01' as timestamp)) from {{ this }}
    )
    {% endif %}
),

deduped as (
    select *
    from new_data
    qualify row_number() over (
        partition by {{ business_key | join(', ') }}, dbt_hash_key
        order by {{ ingestion_time_col }} asc
    ) = 1
)

select * from deduped
{% if is_incremental() %}
where not exists (
    select 1
    from {{ this }} as t
    where t.dbt_hash_key <=> deduped.dbt_hash_key
    {%- for k in business_key %}
      and t.{{ k }} <=> deduped.{{ k }}
    {%- endfor %}
)
{% endif %}

{%- endmacro -%}
