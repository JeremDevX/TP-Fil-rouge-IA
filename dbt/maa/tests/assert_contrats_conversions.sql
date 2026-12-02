-- Un champ facultatif renseigné doit rester renseigné après conversion.
with brut as (
    select
        nullif(trim(id_contrat), '') as id_contrat,
        nullif(trim(date_fin), '') as date_fin,
        nullif(trim(prime_annuelle), '') as prime_annuelle,
        nullif(trim(franchise), '') as franchise
    from {{ referentiel_courant('contrats') }}
)

select contrats.id_contrat
from {{ ref('stg_contrats') }} as contrats
join brut using (id_contrat)
where (brut.date_fin is not null and contrats.date_fin is null)
   or (brut.prime_annuelle is not null and contrats.prime_annuelle is null)
   or (brut.franchise is not null and contrats.franchise is null)
