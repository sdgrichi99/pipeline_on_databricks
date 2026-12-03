{% macro add_scd_columns_if_missing(tracked_columns=[], sk_name='', sk_columns=[]) %}
  {% if execute and not config.get('full_refresh', false) %}
    {% set backup_relation = adapter.get_relation(
      database=this.database,
      schema=this.schema,
      identifier=this.name
    ) %}

    {% if backup_relation is not none %}
      {# tabella esiste (qa): aggiungi e backfill #}
      {% set columns = run_query("select * from " ~ this ~ " limit 0").columns | map(attribute='name') | list %}

      {# aggiungi l3_cdc_signature #}
      {% if 'l3_cdc_signature' not in columns %}
        alter table {{ this }} add column l3_cdc_signature varchar;

        update {{ this }} set l3_cdc_signature =
          {{ dbt_utils.generate_surrogate_key(tracked_columns) }}
        where l3_cdc_signature is null;
      {% endif %}

      {# aggiungi l3_<nome>_sk se passato #}
      {% if sk_name and sk_columns %}
        {% set sk_field = 'l3_' ~ sk_name ~ '_sk' %}
        {% if sk_field not in columns %}
          alter table {{ this }} add column {{ sk_field }} varchar;

          update {{ this }} set {{ sk_field }} =
            {{ dbt_utils.generate_surrogate_key(sk_columns) }}
          where {{ sk_field }} is null;
        {% endif %}
      {% endif %}
    {% endif %}
  {% endif %}
{% endmacro %}
