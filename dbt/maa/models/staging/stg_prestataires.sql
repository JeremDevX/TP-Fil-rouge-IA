-- Silver : raison_sociale (contient un nom de famille) et siret s'arrêtent en bronze.
select
    nullif(trim(id_prestataire), '') as id_prestataire,
    case when type_prestataire in ('garage', 'artisan') then type_prestataire end as type_prestataire,
    case when regexp_full_match(trim(code_postal), '[0-9]{5}') then trim(code_postal) end as code_postal,
    try_cast(agree_maa as boolean) as agree_maa
from {{ referentiel_courant('prestataires') }}
