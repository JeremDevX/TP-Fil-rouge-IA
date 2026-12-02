-- Les contrats retirés restent joignables dans la dimension.
select id_contrat
from {{ ref('stg_rattachements_contrats') }}
except
select id_contrat
from {{ ref('dim_contrat') }}
