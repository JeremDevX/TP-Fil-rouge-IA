-- Une table vide passerait les autres tests sans rien contrôler
select 'assures' as referentiel where (select count(*) from {{ ref('stg_assures') }}) = 0
union all
select 'enquetes' where (select count(*) from {{ ref('stg_enquetes') }}) = 0
