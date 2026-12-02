-- Aucun identifiant direct en gold ni en ml. En ml, les champs sensibles commencent par _audit_.
-- depends_on: {{ ref('ml_features_sinistres') }} {{ ref('fct_sinistres') }} {{ ref('sinistres_rejets') }}
-- depends_on: {{ ref('dim_assure') }} {{ ref('dim_contrat') }} {{ ref('dim_prestataire') }} {{ ref('dim_date') }}
select table_schema, table_name, column_name
from information_schema.columns
where (
    table_schema in ('gold', 'ml')
    and regexp_matches(column_name, '^(id_assure|nom|prenom|email|telephone|iban|date_naissance|raison_sociale|siret|description|payload)$')
) or (
    table_schema = 'ml'
    and not starts_with(column_name, '_audit_')
    and regexp_matches(column_name, '(^|_)(age|sexe|civilite|zone|csp|departement|code_postal|prime)(_|$)')
)
