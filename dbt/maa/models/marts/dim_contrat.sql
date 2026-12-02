-- Un contrat par ligne
select
    id_contrat,
    case when id_assure is not null then {{ pseudonymize('id_assure') }} end as assure_key,
    produit,
    formule,
    date_debut,
    date_fin,
    prime_annuelle,
    franchise,
    plafond_garantie
from {{ ref('stg_rattachements_contrats') }}
