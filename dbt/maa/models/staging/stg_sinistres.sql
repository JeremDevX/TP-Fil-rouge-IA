with evenements as (
    -- rejeu : on garde uniquement le premier message reçu pour chaque sinistre
    select *
    from {{ source('bronze', 'sinistres_events') }}
    qualify row_number() over (
        partition by payload ->> '$.id_sinistre'
        order by ingested_at, source, partition, "offset"
    ) = 1
),

types as (
    select
        *,
        payload ->> '$.id_sinistre' as id_sinistre,
        payload ->> '$.montant_declare' as montant_declare_brut,
        -- "1234,56" devient 1234.56
        try_cast(replace(payload ->> '$.montant_declare', ',', '.') as decimal(12, 2)) as montant_declare,
        try_cast(payload ->> '$.date_survenance' as date) as date_survenance,
        try_cast(payload ->> '$.date_declaration' as date) as date_declaration,
        lower(trim(payload ->> '$.type_sinistre')) as type_sinistre,
        payload ->> '$.id_contrat' as id_contrat,
        payload ->> '$.id_prestataire' as id_prestataire,
        payload ->> '$.canal_declaration' as canal_declaration,
        try_cast(payload ->> '$.heure_survenance' as integer) as heure_survenance,
        try_cast(payload ->> '$.nb_tiers' as integer) as nb_tiers,
        try_cast(payload ->> '$.temoins' as boolean) as temoins,
        try_cast(payload ->> '$.photos_jointes' as integer) as photos_jointes,
        try_cast(payload ->> '$.constat_amiable' as boolean) as constat_amiable
    from evenements
)

select
    *,
    -- sans motif, le sinistre est valide
    case
        when id_contrat is null then 'contrat_manquant'
        when date_survenance is null
            or date_declaration is null
            or date_declaration < date_survenance then 'date_incoherente'
        when montant_declare is null or montant_declare <= 0 then 'montant_invalide'
        when type_sinistre is null or type_sinistre not in (
            'collision', 'bris_de_glace', 'vol', 'vandalisme', 'incendie_vehicule',
            'degat_des_eaux', 'cambriolage', 'incendie', 'bris_de_glace_hab', 'tempete_grele'
        ) then 'type_inconnu'
    end as motif_rejet
from types
