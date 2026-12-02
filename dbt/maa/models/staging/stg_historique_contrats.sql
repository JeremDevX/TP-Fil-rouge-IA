with contrats_types as (
    select
        nullif(trim(id_contrat), '') as id_contrat,
        nullif(trim(id_assure), '') as id_assure,
        lower(trim(produit)) as produit,
        lower(trim(formule)) as formule,
        try_cast(date_debut as date) as date_debut,
        try_cast(nullif(trim(date_fin), '') as date) as date_fin,  -- vide = contrat en cours
        try_cast(nullif(trim(prime_annuelle), '') as decimal(10, 2)) as prime_annuelle,
        try_cast(nullif(trim(franchise), '') as integer) as franchise,
        try_cast(plafond_garantie as integer) as plafond_garantie,
        _source_sha256
    from {{ source('bronze', 'contrats') }}
)

select
    id_contrat,
    id_assure,
    case when produit in ('auto', 'habitation') then produit end as produit,
    case
        when produit = 'auto' and formule in ('tiers', 'tiers_plus', 'tous_risques') then formule
        when produit = 'habitation' and formule in ('essentielle', 'confort', 'premium') then formule
    end as formule,
    date_debut,
    date_fin,
    prime_annuelle,
    franchise,
    case when plafond_garantie > 0 then plafond_garantie end as plafond_garantie,
    _source_sha256
from contrats_types
