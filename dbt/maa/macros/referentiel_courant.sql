{% macro referentiel_courant(referentiel) %}
    {% set brut = source('bronze', referentiel) %}
    {% set imports = source('bronze', 'referentiels_imports') %}
    (
        select *
        from {{ brut }}
        where _source_sha256 = (
            {% if execute and load_relation(imports) is none %}
                -- Une ancienne base ne donne pas l'ordre de réception de plusieurs exports.
                select case
                    when count(distinct _source_sha256) > 1 then error(
                        'Plusieurs versions de {{ referentiel }}. '
                        || 'Relancez ingestion/load_referentiels.py avec les exports à utiliser.'
                    )
                    else min(_source_sha256)
                end
                from {{ brut }}
            {% else %}
                select _source_sha256
                from {{ imports }}
                where referentiel = '{{ referentiel }}'
                order by ordre_import desc
                limit 1
            {% endif %}
        )
    )
{% endmacro %}
