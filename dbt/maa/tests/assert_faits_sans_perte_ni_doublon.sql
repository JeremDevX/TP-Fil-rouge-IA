-- Les sinistres valides de silver et les faits doivent être identiques sur les valeurs contrôlées. Une ligne renvoyée = échec.
with silver as (
    select
        id_sinistre,
        montant_declare,
        id_prestataire,
        date_diff('day', date_survenance, date_declaration) as delai_declaration_jours
    from {{ ref('stg_sinistres') }}
    where motif_rejet is null
),

faits as (
    select id_sinistre, montant_declare, id_prestataire, delai_declaration_jours
    from {{ ref('fct_sinistres') }}
),

manquants as (
    select * from silver
    except all
    select * from faits
),

en_trop as (
    select * from faits
    except all
    select * from silver
)

select * from manquants
union all
select * from en_trop
