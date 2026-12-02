select * exclude (_source_sha256)
from {{ referentiel_courant('contrats', ref('stg_historique_contrats')) }}
