-- Tous les rejets de silver doivent être en quarantaine. Une ligne renvoyée = échec.
with rejets_silver as (
    select source, partition, "offset"
    from {{ ref('stg_sinistres') }}
    where motif_rejet is not null
),
rejets_gold as (
    select source, partition, "offset"
    from {{ ref('sinistres_rejets') }}
),
manquants as (
    select * from rejets_silver
    except all
    select * from rejets_gold
),
excedents as (
    select * from rejets_gold
    except all
    select * from rejets_silver
)

select * from manquants
union all
select * from excedents
