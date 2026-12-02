-- Le code de l'enquêteur ne sert pas au score : il reste en bronze
select
    nullif(trim(id_sinistre), '') as id_sinistre,
    try_cast(date_ouverture as date) as date_ouverture,
    try_cast(date_cloture as date) as date_cloture,
    conclusion
from {{ referentiel_courant('enquetes') }}
