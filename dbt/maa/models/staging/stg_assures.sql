-- Nom, email, téléphone et IBAN ne servent pas au score : ils restent en bronze
select
    nullif(trim(id_assure), '') as id_assure,
    sexe,
    try_cast(date_naissance as date) as date_naissance,
    nullif(trim(code_postal), '') as code_postal,
    zone,
    csp,
    try_cast(date_adhesion as date) as date_adhesion
from {{ referentiel_courant('assures') }}
