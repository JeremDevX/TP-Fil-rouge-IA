select
    nullif(trim(id_contrat), '') as id_contrat,
    nullif(trim(id_assure), '') as id_assure,
    lower(produit) as produit,
    lower(formule) as formule,
    try_cast(date_debut as date) as date_debut,
    try_cast(nullif(trim(date_fin), '') as date) as date_fin,  -- vide = contrat en cours
    try_cast(nullif(trim(prime_annuelle), '') as decimal(10, 2)) as prime_annuelle,
    try_cast(nullif(trim(franchise), '') as integer) as franchise,
    try_cast(plafond_garantie as integer) as plafond_garantie
from {{ referentiel_courant('contrats') }}
