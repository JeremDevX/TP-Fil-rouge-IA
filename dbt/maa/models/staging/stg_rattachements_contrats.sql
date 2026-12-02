-- Un rattachement par contrat. Priorité à l'export courant, puis à la dernière version connue.
{% set imports = source('bronze', 'referentiels_imports') %}
{% set imports_disponibles = not execute or load_relation(imports) is not none %}

with versions as (
    select id_contrat, id_assure, true as courant, null::bigint as ordre_import
    from {{ ref('stg_contrats') }}

    union all

    select
        nullif(trim(c.id_contrat), '') as id_contrat,
        nullif(trim(c.id_assure), '') as id_assure,
        false as courant,
        {{ 'i.ordre_import' if imports_disponibles else 'null::bigint' }} as ordre_import
    from {{ source('bronze', 'contrats') }} as c
    {% if imports_disponibles %}
    left join {{ imports }} as i
        on i.referentiel = 'contrats' and i._source_sha256 = c._source_sha256
    {% endif %}
),

derniers as (
    select id_contrat, id_assure
    from versions
    where id_contrat is not null
    qualify dense_rank() over (
        partition by id_contrat order by courant desc, ordre_import desc nulls last
    ) = 1
)

select
    id_contrat,
    -- Un historique sans ordre et des liens contradictoires laissent le rattachement indéterminé.
    case when count(distinct id_assure) = 1 and count(id_assure) = count(*)
         then min(id_assure) end as id_assure
from derniers
group by id_contrat
