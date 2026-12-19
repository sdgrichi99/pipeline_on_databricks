{% macro scd_type2(model_ref) %}
  {{ adapter.dispatch('scd_type2', 'pipeline_on_databricks')(model_ref) }}
{% endmacro %}

{% macro default__scd_type2(model_ref) %}

    {% set incremental_business_key = config.require('incremental_business_key') %}
    {% set valid_from_datetime = config.require('valid_from_datetime') %}
    {% set ingestion_datetime = config.get('ingestion_datetime', default='process_date') %}
    {% set dedup_tiebreaker = config.get('dedup_tiebreaker') %}
    {% set allow_schema_drift = config.get('allow_schema_drift', default=False) %}

    {% if incremental_business_key is string %}
        {% set incremental_business_key = [incremental_business_key] %}
    {% endif %}

with

source as (
    select * from {{ model_ref }}
),

delta as (
    select
        *,
        {{ dbt_utils.generate_surrogate_key(incremental_business_key) }} as dbt_incremental_key
    from source
    {% if is_incremental() %}
        where {{ ingestion_datetime }} > (select max({{ ingestion_datetime }}) from {{ this }})
    {% endif %}
),

deduplication as (
    select
        *,
        {{ valid_from_datetime }} as dbt_valid_from_datetime,
        {{ dbt.current_timestamp() }} as dbt_inserted_datetime
    from delta
    qualify row_number() over (
        partition by dbt_incremental_key, {{ valid_from_datetime }}
        order by {{ ingestion_datetime }} desc{% if dedup_tiebreaker %}, {{ dedup_tiebreaker }}{% endif %}
    ) = 1
),

schema_drift_and_updates_handling as (
    {% if is_incremental() %}

        {% if allow_schema_drift %}
            {% set columns_delta = adapter.get_columns_in_relation(model_ref) | map(attribute='column') | list %}
            {% set columns_this = adapter.get_columns_in_relation(this) | map(attribute='column') | list %}
            {% set columns_in_delta_not_in_this = columns_delta | reject('in', columns_this) | list %}
        {% endif %}

        select {{ dbt_utils.star(from=this, except=['dbt_valid_to_datetime']) }}
        {% if allow_schema_drift %}
            {% for column in columns_in_delta_not_in_this %}
                {{ column }}{% if not loop.last %},{% endif %}
            {% endfor %}
        {% endif %}
        from deduplication

        union all

        select {{ dbt_utils.star(from=this, except=['dbt_valid_to_datetime']) }}
        {% if allow_schema_drift %}
            {% for column in columns_in_delta_not_in_this %}
                null as {{ column }}{% if not loop.last %},{% endif %}
            {% endfor %}
        {% endif %}
        from {{ this }} as current_table
        where exists (
            select 1 from deduplication
            where current_table.dbt_incremental_key = deduplication.dbt_incremental_key
        )
    {% else %}

        select * from deduplication

    {% endif %}
),

merge_deduplication as (
    select *
    from schema_drift_and_updates_handling
    qualify row_number() over (
        partition by dbt_incremental_key, {{ valid_from_datetime }}
        order by dbt_inserted_datetime desc
    ) = 1
),

final as (
    select
        *,
        {{ calc_validity_end_dtm('dbt_valid_from_datetime', ['dbt_incremental_key']) }} as dbt_valid_to_datetime
    from merge_deduplication
)

select *
from final

{% endmacro %}
