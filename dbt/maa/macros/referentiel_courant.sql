{% macro referentiel_courant(referentiel, relation=none) %}
    {% set brut = source('bronze', referentiel) %}
    {% set imports = source('bronze', 'referentiels_imports') %}
    {% set imports_disponibles = not execute or load_relation(imports) is not none %}
    (
        select *
        from {{ relation if relation is not none else brut }}
        where _source_sha256 = (
            {% if imports_disponibles %}
                with derniere_importee as (
                    select _source_sha256
                    from {{ imports }}
                    where referentiel = '{{ referentiel }}'
                    order by ordre_import desc
                    limit 1
                )
                select _source_sha256 from derniere_importee
                union all
            {% endif %}

            -- Une ancienne base ne donne pas l'ordre de réception de plusieurs exports.
            select case
                when count(distinct _source_sha256) > 1 then error(
                    'Plusieurs versions de {{ referentiel }}. '
                    || 'Relancez ingestion/load_referentiels.py avec les exports à utiliser, puis lancez make dbt.'
                )
                else min(_source_sha256)
            end
            from {{ brut }}
            {% if imports_disponibles %}
                where not exists (select 1 from derniere_importee)
            {% endif %}
            having count(*) > 0
        )
    )
{% endmacro %}
