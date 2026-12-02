-- Un jour par ligne, du premier accident à la dernière déclaration
with bornes as (
    select
        min(date_survenance) as debut,
        max(date_declaration) as fin
    from {{ ref('fct_sinistres') }}
)

select
    cast(jour as date) as date_jour,
    year(jour) as annee,
    quarter(jour) as trimestre,
    month(jour) as mois,
    isodow(jour) as jour_semaine,
    isodow(jour) >= 6 as est_weekend
from bornes, unnest(generate_series(debut, fin, interval 1 day)) as jours(jour)
