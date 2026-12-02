-- Les sinistres valides de silver et les faits doivent être identiques. Une ligne renvoyée = échec.
with silver as (
    select id_sinistre, montant_declare
    from {{ ref('stg_sinistres') }}
    where motif_rejet is null
),

faits as (
    select id_sinistre, montant_declare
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
