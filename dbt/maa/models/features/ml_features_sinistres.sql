-- Une ligne par sinistre valide. Le rôle de chaque colonne est dans ml_features_sinistres.yml.
with imports_dates as (
    {{ referentiels_imports_dates() }}
),

exports as (
    select referentiel, _source_sha256, enregistre_le
    from imports_dates
    -- Un export déjà dépassé dans l'ordre d'import ne peut pas redevenir courant.
    qualify ordre_import = max(ordre_import) over (
        partition by referentiel order by enregistre_le
        range between unbounded preceding and current row
    )
),

-- Des doublons contradictoires rendraient la référence incertaine et multiplieraient le fait.
contrats_par_export as (
    select * from (
        select distinct id_contrat, _source_sha256, id_assure, produit, formule, date_debut,
                        franchise, plafond_garantie
        from {{ ref('stg_historique_contrats') }}
    )
    qualify count(*) over (partition by id_contrat, _source_sha256) = 1
),

prestataires_par_export as (
    select * from (
        select distinct nullif(trim(id_prestataire), '') as id_prestataire, _source_sha256,
                        try_cast(agree_maa as boolean) as agree_maa
        from {{ source('bronze', 'prestataires') }}
    )
    qualify count(*) over (partition by id_prestataire, _source_sha256) = 1
)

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
    -- Compter les dates de déclaration strictement antérieures pour le détenteur connu à chaque date.
    case when c.id_assure is not null then count(*) over (
        partition by c.id_assure order by f.date_declaration
        range between interval 365 days preceding and interval 1 day preceding
    ) end as nb_sinistres_12m_avant,

    -- Label : 1 fraude, 0 légitime, NULL si le dossier n'a pas été enquêté.
    case e.conclusion when 'fraude_confirmee' then 1 when 'sinistre_legitime' then 0 end as label,
    e.date_cloture as _meta_date_cloture_enquete,

    -- Audit d'équité seulement : interdit à l'entraînement et au score.
    {{ tranche_age('a.date_naissance', 'f.date_declaration') }} as _audit_tranche_age,
    a.zone as _audit_zone,
    a.sexe as _audit_sexe
from {{ ref('fct_sinistres') }} f
-- Choisir l'export complet avant de chercher l'identifiant conserve les retraits de lignes.
-- La déclaration est datée au jour près : borne exclusive à 00 h 00 UTC.
asof left join (select * from exports where referentiel = 'contrats') ic
    on (f.date_declaration::timestamp at time zone 'UTC') > ic.enregistre_le
asof left join (select * from exports where referentiel = 'prestataires') ip
    on (f.date_declaration::timestamp at time zone 'UTC') > ip.enregistre_le
left join contrats_par_export c on c.id_contrat = f.id_contrat and c._source_sha256 = ic._source_sha256
left join prestataires_par_export p on p.id_prestataire = f.id_prestataire and p._source_sha256 = ip._source_sha256
left join {{ ref('stg_rattachements_contrats') }} sc on sc.id_contrat = f.id_contrat
left join {{ ref('stg_assures') }} a on a.id_assure = sc.id_assure
left join {{ ref('stg_enquetes') }} e on e.id_sinistre = f.id_sinistre
