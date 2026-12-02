-- Quarantaine : une ligne par événement retenu pour un rejet, avec son motif et sa position en bronze
select
    motif_rejet,
    source,
    partition,
    "offset",
    ingested_at
from {{ ref('stg_sinistres') }}
where motif_rejet is not null
