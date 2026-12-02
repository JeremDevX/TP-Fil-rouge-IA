-- Un sinistre a un label si, et seulement si, il a été enquêté, et ce label suit la conclusion
select f.id_sinistre
from {{ ref('ml_features_sinistres') }} as f
left join {{ ref('stg_enquetes') }} as e on e.id_sinistre = f.id_sinistre
where f.label is distinct from case e.conclusion
    when 'fraude_confirmee' then 1
    when 'sinistre_legitime' then 0
end
