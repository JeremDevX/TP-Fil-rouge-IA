-- Chaque sinistre doit trouver ses quatre dimensions. Une ligne renvoyée = échec.
select f.id_sinistre
from {{ ref('fct_sinistres') }} as f
left join {{ ref('dim_assure') }} as a on a.assure_key = f.assure_key
left join {{ ref('dim_contrat') }} as c on c.id_contrat = f.id_contrat
left join {{ ref('dim_prestataire') }} as p on p.id_prestataire = f.id_prestataire
left join {{ ref('dim_date') }} as s on s.date_jour = f.date_survenance
left join {{ ref('dim_date') }} as d on d.date_jour = f.date_declaration
where a.assure_key is null
   or c.id_contrat is null
   or (f.id_prestataire is not null and p.id_prestataire is null)
   or s.date_jour is null
   or d.date_jour is null
