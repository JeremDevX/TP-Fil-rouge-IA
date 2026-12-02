-- Quarantaine : un sinistre invalide par ligne, avec son motif et sa position en bronze
select
    id_sinistre,
    motif_rejet,
    id_contrat,
    date_survenance,
    date_declaration,
    type_sinistre,
    montant_declare_brut,
    source,
    partition,
    "offset",
    ingested_at
from {{ ref('stg_sinistres') }}
where motif_rejet is not null
