with evenements as (
    select
        *,
        try_cast(payload as json) as payload_json,
        nullif(trim(payload_json ->> '$.id_sinistre'), '') as id_sinistre
    from {{ source('bronze', 'sinistres_events') }}
    -- rejeu : on garde uniquement le premier message reçu pour chaque sinistre identifié
    qualify id_sinistre is null or row_number() over (
        partition by id_sinistre
        order by ingested_at, source, partition, "offset"
    ) = 1
),

types as (
    select
        *,
        payload_json ->> '$.montant_declare' as montant_declare_brut,
        -- "1234,56" devient 1234.56
        try_cast(replace(montant_declare_brut, ',', '.') as decimal(12, 2)) as montant_declare,
        try_cast(payload_json ->> '$.date_survenance' as date) as date_survenance,
        try_cast(payload_json ->> '$.date_declaration' as date) as date_declaration,
        lower(trim(payload_json ->> '$.type_sinistre')) as type_sinistre,
        nullif(trim(payload_json ->> '$.id_contrat'), '') as id_contrat,
        nullif(trim(payload_json ->> '$.id_prestataire'), '') as id_prestataire,
        payload_json ->> '$.canal_declaration' as canal_declaration,
        try_cast(payload_json ->> '$.heure_survenance' as integer) as heure_survenance,
        try_cast(payload_json ->> '$.nb_tiers' as integer) as nb_tiers,
        try_cast(payload_json ->> '$.temoins' as boolean) as temoins,
        try_cast(payload_json ->> '$.photos_jointes' as integer) as photos_jointes,
        try_cast(payload_json ->> '$.constat_amiable' as boolean) as constat_amiable,
        payload_json ->> '$.description' as description
    from evenements
)

select
    * exclude (payload_json),
    -- sans motif, le sinistre est valide
    case
        when payload_json is null then 'json_invalide'
        when id_sinistre is null then 'id_sinistre_manquant'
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
