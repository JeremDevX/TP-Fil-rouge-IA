select
    nullif(trim(id_contrat), '') as id_contrat,
    nullif(trim(id_assure), '') as id_assure,
    lower(produit) as produit,
    lower(formule) as formule,
    try_cast(date_debut as date) as date_debut,
    try_cast(nullif(date_fin, '') as date) as date_fin,  -- vide = contrat en cours
    try_cast(prime_annuelle as decimal(10, 2)) as prime_annuelle,
    try_cast(franchise as integer) as franchise,
    try_cast(plafond_garantie as integer) as plafond_garantie
from {{ source('bronze', 'contrats') }}
