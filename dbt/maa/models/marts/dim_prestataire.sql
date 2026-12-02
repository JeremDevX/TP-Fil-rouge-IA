-- Un garage ou artisan par ligne
select
    id_prestataire,
    type_prestataire,
    left(code_postal, 2) as departement,
    agree_maa
from {{ ref('stg_prestataires') }}
