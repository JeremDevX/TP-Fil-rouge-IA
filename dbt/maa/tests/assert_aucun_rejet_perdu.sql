-- Tous les rejets de silver doivent être en quarantaine. Une ligne renvoyée = échec.
with comptes as (
    select
        (select count(*) from {{ ref('stg_sinistres') }} where motif_rejet is not null) as rejets_silver,
        (select count(*) from {{ ref('sinistres_rejets') }}) as rejets_gold
)

select * from comptes where rejets_silver <> rejets_gold
