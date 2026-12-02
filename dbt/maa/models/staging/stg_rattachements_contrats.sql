-- Un rattachement par contrat. Priorité à l'export courant, puis à la dernière version connue.
{% set imports = source('bronze', 'referentiels_imports') %}
{% set imports_disponibles = not execute or load_relation(imports) is not none %}

with versions as (
    select *, true as courant, null::bigint as ordre_import
    from {{ ref('stg_contrats') }}

    union all

    select
        c.* exclude (_source_sha256),
        false as courant,
        {{ 'i.ordre_import' if imports_disponibles else 'null::bigint' }} as ordre_import
    from {{ ref('stg_historique_contrats') }} as c
    {% if imports_disponibles %}
    left join {{ imports }} as i
        on i.referentiel = 'contrats' and i._source_sha256 = c._source_sha256
    {% endif %}
),

derniers as (
    select
        id_contrat,
        id_assure,
        struct_pack(
            produit := produit,
            formule := formule,
            date_debut := date_debut,
            date_fin := date_fin,
            prime_annuelle := prime_annuelle,
            franchise := franchise,
            plafond_garantie := plafond_garantie
        ) as contrat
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
         then min(id_assure) end as id_assure,
    -- Sans ordre, ne restituer le contrat que si les versions décrivent les mêmes conditions.
    unnest(case when count(distinct contrat) = 1 then min(contrat) end)
from derniers
group by id_contrat
