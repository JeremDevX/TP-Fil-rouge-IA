-- Les features doivent contenir exactement les sinistres de la table de faits
(
    select id_sinistre, montant_declare from {{ ref('fct_sinistres') }}
    except all
    select id_sinistre, montant_declare from {{ ref('ml_features_sinistres') }}
)
union all
(
    select id_sinistre, montant_declare from {{ ref('ml_features_sinistres') }}
    except all
    select id_sinistre, montant_declare from {{ ref('fct_sinistres') }}
)
