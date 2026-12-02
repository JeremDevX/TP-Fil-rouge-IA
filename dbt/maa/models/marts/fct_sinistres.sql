-- Table de faits : une ligne par sinistre valide
select
    s.id_sinistre,
    s.id_contrat,
    -- sans assuré trouvé, la clé reste vide (sinon le hachage donnerait une fausse clé)
    case when c.id_assure is not null then {{ pseudonymize('c.id_assure') }} end as assure_key,
    s.id_prestataire,
    s.date_survenance,
    s.date_declaration,
    date_diff('day', s.date_survenance, s.date_declaration) as delai_declaration_jours,
    s.heure_survenance,
    s.type_sinistre,
    case when s.canal_declaration in ('application', 'agence', 'telephone', 'chatbot')
         then s.canal_declaration end as canal_declaration,
    s.montant_declare,
    s.nb_tiers,
    s.temoins,
    s.photos_jointes,
    s.constat_amiable
from {{ ref('stg_sinistres') }} as s
left join {{ ref('stg_rattachements_contrats') }} as c on c.id_contrat = s.id_contrat
where s.motif_rejet is null
