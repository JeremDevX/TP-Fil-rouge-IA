-- Silver : raison_sociale (contient un nom de famille) et siret s'arrêtent en bronze.
select
    nullif(trim(id_prestataire), '') as id_prestataire,
    type_prestataire,
    nullif(code_postal, '') as code_postal,
    try_cast(agree_maa as boolean) as agree_maa
from {{ source('bronze', 'prestataires') }}
