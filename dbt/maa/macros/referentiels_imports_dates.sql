{% macro referentiels_imports_dates() %}
    {% set imports = source('bronze', 'referentiels_imports') %}
    {% set colonnes = [] %}
    {% if execute and load_relation(imports) is not none %}
        {% set colonnes = adapter.get_columns_in_relation(imports) | map(attribute='name') | list %}
    {% endif %}

    {% if 'enregistre_le' in colonnes %}
        select referentiel, _source_sha256, ordre_import, enregistre_le
        from {{ imports }}
        where enregistre_le is not null
    {% else %}
        -- Une ancienne base ne permet pas de savoir quand ces exports étaient disponibles.
        select null::varchar as referentiel, null::varchar as _source_sha256,
               null::bigint as ordre_import, null::timestamptz as enregistre_le
        where false
    {% endif %}
{% endmacro %}
