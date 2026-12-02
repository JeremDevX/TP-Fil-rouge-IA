# L2 · Vérifier le pipeline et le schéma en étoile

Point de départ du 20 novembre 2026 `2acbb05`. Le 2 décembre, nous avons construit L2 sur la base de démo à partir du Bronze déjà alimenté par Kafka et des quatre exports de référence. Le lot `sinistres_events_2026_01.jsonl` reste réservé à la séance du 4 février 2027.

## Refaire le build sur la base de démo

Depuis la racine, activer l’environnement Python avec `source .venv/bin/activate` et définir `MAA_PSEUDO_SALT_FILE` vers le fichier privé du poste. Si Bronze est déjà chargé, le build reprend ces tables. [Configuration du sel](../INSTALL.md#sel-de-pseudonymisation-l2)

```bash
cd dbt/maa
export DBT_SEND_ANONYMOUS_USAGE_STATS=false
dbt build --profiles-dir .
dbt docs generate --profiles-dir .
```

Le build natif a donné `PASS=96 WARN=0 ERROR=0 SKIP=0`. Les 14 modèles, 78 tests de données et 4 tests unitaires ont réussi. Les cinq tables Bronze ont conservé leur contenu. Les sept tests Python et la génération de la documentation dbt ont également réussi. Conserver la sortie complète et le catalogue sur le poste.

## Vérifier les comptages et la quarantaine

| Mesure | Observé |
| --- | ---: |
| Événements Bronze reçus par Kafka | 12 080 |
| Sinistres distincts en Silver | 12 000 |
| Sinistres valides en Gold | 11 883 |
| Identifiants en double dans la table de faits | 0 |
| Entrées de quarantaine | 117 |

En Silver, la clé est de type `VARCHAR` et le montant de type `DECIMAL(12,2)`. Relire la même position Kafka laisse Bronze inchangé. Si une déclaration est republiée à une nouvelle position, Bronze conserve sa transmission et Silver déduplique par identifiant de sinistre. La quarantaine conserve les événements retenus pour un rejet, y compris ceux dont la clé manque ou dont le message est illisible. Le contrôle a compté 60 déclarations datées d’avant la survenance et classées `date_incoherente`. [Règles Silver](../../dbt/maa/models/staging/stg_sinistres.sql) · [Contrôle de parité des faits](../../dbt/maa/tests/assert_faits_sans_perte_ni_doublon.sql)

## Lire le schéma en étoile

Une ligne de `fct_sinistres` représente un sinistre valide. La clé `assure_key` est pseudonymisée. Le prestataire est facultatif. Pour un prestataire renseigné, la clé identifie une ligne de la dimension. Les dates de survenance et de déclaration se joignent chacune à `dim_date.date_jour`.

```mermaid
erDiagram
    dim_assure ||..o{ fct_sinistres : assure_key
    dim_contrat ||..o{ fct_sinistres : id_contrat
    dim_prestataire |o..o{ fct_sinistres : id_prestataire
    dim_date ||..o{ fct_sinistres : date_survenance
    dim_date ||..o{ fct_sinistres : date_declaration
```

Les jointures de l’étoile gardent 11 883 lignes. La table `sinistres_rejets` conserve le motif et la provenance Bronze de chaque événement mis en quarantaine. Le graphe dbt indique les dépendances entre modèles. [Test des jointures de l’étoile](../../dbt/maa/tests/assert_etoile_complete.sql) · [Test de conservation des rejets](../../dbt/maa/tests/assert_aucun_rejet_perdu.sql)

## Vérifier les conclusions et les champs d’audit

```sql
select count(*) as non_enquetes, count(m.label) as labels_renseignes
from ml.ml_features_sinistres m
left join silver.stg_enquetes e using (id_sinistre)
where e.id_sinistre is null;
```

Le résultat est **9 067 dossiers non enquêtés et 0 label renseigné**. Le label vaut `NULL` quand la conclusion est inconnue, `0` pour un sinistre légitime et `1` pour une fraude confirmée. La configuration autorise les 16 colonnes de rôle `feature` pour le futur entraînement et réserve les trois colonnes `_audit_*` au contrôle d’équité.

Sur la base de démo issue de L1, sept variables historiques sont entièrement à `NULL`. La base contient un export unique par référentiel et aucun registre d’import. Le modèle a besoin d’un export enregistré avant 00 h 00 UTC le jour de déclaration pour reconstituer ces valeurs. [Rôles des colonnes ML](../../dbt/maa/models/features/ml_features_sinistres.yml) · [Règle de sélection des exports](../architecture.md)

## Brouillon pour le 14 janvier 2027

| Source | Consommateur et usage |
| --- | --- |
| Déclarations Kafka sur `maa.sinistres.declares.v1` | Le consommateur L1 alimente Bronze. dbt prépare Silver, les faits et la quarantaine. |
| Exports d’assurés, de contrats et de prestataires | dbt construit les dimensions et prépare les attributs de contexte. Le futur service de score sélectionnera les variables de rôle `feature`. |
| Export des enquêtes | Silver prépare les conclusions et leurs dates de clôture, repères métier des labels pour le futur entraînement. |

Les métadonnées de la base de démo confirment que `email` et `iban` figurent uniquement dans `bronze.assures`. Silver les écarte dès la projection. Le test de schéma échoue si une colonne porte l’un de ces noms en Gold ou en ML. Réserver la lecture du brut aux personnes qui en ont besoin. [Métadonnées des sources](../../dbt/maa/models/staging/_sources.yml) · [Test des colonnes protégées](../../dbt/maa/tests/assert_colonnes_protegees.sql)

- **L3.** Préparer le catalogue, les responsabilités, les habilitations, la lignée et le contrat de données de `fct_sinistres`.
- **L4.** Préparer les contrôles qualité du producteur, les tests dbt, la revue par IA et leur intégration continue.
