select count(*) as nombre_enquetes_dates_incoherentes
from {{ ref('stg_enquetes') }} as e
left join {{ ref('stg_sinistres') }} as s on s.id_sinistre = e.id_sinistre
where e.date_ouverture < s.date_declaration
   or e.date_cloture < e.date_ouverture
having count(*) > 0
