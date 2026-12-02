-- Un assuré par ligne : numéro remplacé par un code, âge et lieu regroupés
select
    case when id_assure is not null then {{ pseudonymize('id_assure') }} end as assure_key,
    sexe,
    {{ tranche_age('date_naissance', "cast('" ~ var('date_reference') ~ "' as date)") }} as tranche_age,
    zone,
    left(code_postal, 2) as departement,
    csp,
    year(date_adhesion) as annee_adhesion
from {{ ref('stg_assures') }}
