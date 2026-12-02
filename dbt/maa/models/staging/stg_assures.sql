-- Nom, email, téléphone et IBAN ne servent pas au score : ils restent en bronze
select
    nullif(trim(id_assure), '') as id_assure,
    case when sexe in ('F', 'M') then sexe end as sexe,
    try_cast(date_naissance as date) as date_naissance,
    case when regexp_full_match(trim(code_postal), '[0-9]{5}') then trim(code_postal) end as code_postal,
    case when zone in ('urbaine', 'periurbaine', 'rurale') then zone end as zone,
    case when csp in (
        'cadre', 'employe', 'ouvrier', 'artisan_commercant', 'etudiant', 'retraite',
        'profession_intermediaire', 'sans_activite'
    ) then csp end as csp,
    try_cast(date_adhesion as date) as date_adhesion
from {{ referentiel_courant('assures') }}
