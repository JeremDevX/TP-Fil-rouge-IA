-- Une ligne par sinistre valide. Le rôle de chaque colonne est dans ml_features_sinistres.yml.
select
    f.id_sinistre,
    f.date_declaration,

    -- Variables explicatives : connues au moment de la déclaration.
    f.type_sinistre,
    f.canal_declaration,
    f.montant_declare,
    f.montant_declare / c.plafond_garantie as ratio_montant_plafond,
    f.delai_declaration_jours,
    date_diff('day', c.date_debut, f.date_survenance) as anciennete_contrat_jours,
    f.heure_survenance,
    f.nb_tiers,
    f.temoins,
    f.photos_jointes,
    f.constat_amiable,
    c.produit,
    c.formule,
    c.franchise,
    p.agree_maa as prestataire_agree,
    -- Strictement avant la déclaration : jamais d'information venue du futur.
    count(*) over (
        partition by f.assure_key order by f.date_declaration
        range between interval 365 days preceding and interval 1 day preceding
    ) as nb_sinistres_12m_avant,

    -- Label : 1 fraude, 0 légitime, NULL si le dossier n'a pas été enquêté.
    case e.conclusion when 'fraude_confirmee' then 1 when 'sinistre_legitime' then 0 end as label,
    e.date_cloture as _meta_date_cloture_enquete,

    -- Audit d'équité seulement : interdit à l'entraînement et au score.
    {{ tranche_age('a.date_naissance', 'f.date_declaration') }} as _audit_tranche_age,
    a.zone as _audit_zone,
    a.sexe as _audit_sexe
from {{ ref('fct_sinistres') }} f
left join {{ ref('dim_contrat') }} c on c.id_contrat = f.id_contrat
left join {{ ref('dim_prestataire') }} p on p.id_prestataire = f.id_prestataire
left join {{ ref('stg_rattachements_contrats') }} sc on sc.id_contrat = f.id_contrat
left join {{ ref('stg_assures') }} a on a.id_assure = sc.id_assure
left join {{ ref('stg_enquetes') }} e on e.id_sinistre = f.id_sinistre
