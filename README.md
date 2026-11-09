# pipeline-etl : banc d'essai réel du pipeline auto-réparateur

Un vrai pipeline de données, prêt à lancer avec Docker, pour essayer l'auto-réparateur
de bout en bout :

- **Airflow 2.10** exécute le projet dbt ;
- **un entrepôt PostgreSQL 16** contient les données open source
  [Jaffle Shop](https://github.com/dbt-labs/jaffle_shop) (dbt Labs, Apache 2.0), soit 100 clients,
  99 commandes et 113 paiements ;
- **un projet dbt** construit les modèles `staging` (contrats appliqués) puis `marts` ;
- **un DAG de simulation** injecte des pannes réalistes dans les données brutes.

```
GitHub (ce dépôt) ──clone à chaque run──▶ Airflow : jaffle_shop_dbt ──dbt run──▶ entrepôt
       ▲                                        │                                  │
       │ Pull Request                           │ runs et logs                     │ échantillon
       │                                        ▼                                  ▼ (lecture seule)
       └───────────────────────────── auto-réparateur ◀────────────────────────────┘
```

## Démarrer (Windows, Docker Desktop)

```powershell
git clone https://github.com/KIRaDV777/pipeline-etl.git
cd pipeline-etl
copy .env.example .env      # facultatif : pour un dépôt privé, renseigner PIPELINE_GIT_TOKEN
docker compose up -d --build
```

Après une ou deux minutes, Airflow répond sur http://localhost:8080 (`admin` / `admin`).
Lancez une première fois le DAG **jaffle_shop_dbt** : il doit réussir (5 modèles).

| Service | Adresse | Identifiants |
| --- | --- | --- |
| Airflow (interface et API REST) | http://localhost:8080 | `admin` / `admin` |
| Entrepôt PostgreSQL | `localhost:5433`, base `entrepot` | lecture seule : `autorepair_reader` / `lecture-seule` |

Le DAG clone ce dépôt depuis GitHub à chaque run : un correctif fusionné sert au run suivant.
Pour un dépôt privé, créez un jeton GitHub en lecture seule (*Contents : Read*) et mettez-le
dans `.env` (`PIPELINE_GIT_TOKEN`), jamais dans un fichier versionné. Si vous videz
`PIPELINE_GIT_URL`, c'est le dossier local qui est exécuté.

## Brancher l'auto-réparateur

Dans l'interface de l'auto-réparateur (http://localhost:3000) :

1. **Intégrations › Dépôts Git** : l'App GitHub doit être installée sur `pipeline-etl`.
2. **Intégrations › Orchestrateurs et sources**, nouveau connecteur **Airflow** :
   URL `http://localhost:8080`, API `v1`, authentification `basic`, utilisateur `admin`,
   mot de passe `admin`. Cliquez sur **Vérifier** : la santé doit passer à « ok ».
3. Nouveau connecteur **PostgreSQL** (source en lecture seule) : hôte `127.0.0.1`, port `5433`,
   base `entrepot`, utilisateur `autorepair_reader`, mot de passe `lecture-seule`,
   SSL `disable`, schéma par défaut `raw`.
4. **Nouveau pipeline** : nom `Jaffle Shop`, orchestrateur **Airflow**, identifiant
   `jaffle_shop_dbt`, dépôt `KIRaDV777/pipeline-etl`.
5. Dans « Affectation aux pipelines », pour **Jaffle Shop** : orchestrateur = le connecteur
   Airflow, source = le connecteur PostgreSQL.

L'auto-réparateur lit les runs d'Airflow toutes les 2 minutes.

## Simuler une panne

Dans Airflow, DAG **simuler_panne** › *Trigger DAG w/ config* › choisir le scénario. Le DAG
modifie les données brutes, comme le ferait un fournisseur, puis lance `jaffle_shop_dbt`,
qui échoue. Dans les 2 minutes, l'incident apparaît dans l'auto-réparateur. Il est diagnostiqué,
un correctif est testé en sandbox, puis une Pull Request est ouverte sur ce dépôt.

| Scénario | Ce qui change dans les données | Erreur réelle | Correctif attendu |
| --- | --- | --- | --- |
| `colonne_renommee` | `payments.amount` devient `amount_cents` | `column "amount" does not exist` | lire `amount_cents` dans `stg_payments` |
| `valeurs_nulles` | 3 commandes sans client | `null value … violates not-null constraint` | quarantaine des lignes nulles |
| `doublons` | 2 paiements livrés deux fois | `duplicate key value violates unique constraint` | `select distinct` dans `stg_payments` |
| `format_date` | dates au format `JJ/MM/AAAA` | `date/time field value out of range` | `to_date(order_date, 'DD/MM/YYYY')` |
| `format_nombre` | montants « 1,000 » (séparateur de milliers) | `invalid input syntax for type numeric` | retirer le séparateur avant conversion |
| `valeur_aberrante` | un montant de 999 999 999,99 | `numeric field overflow` | quarantaine de la ligne hors limite |
| `remise_en_etat` | données d'origine | aucune | — |

Chaque scénario repart des données d'origine : un seul est actif à la fois.

Après **Approuver** dans la file de validation, la Pull Request est fusionnée. L'auto-réparateur
relance alors `jaffle_shop_dbt` par le connecteur. Le run clone le code corrigé, réussit, et
l'incident est clos.

## Refaire un essai

Le correctif fusionné reste sur `main` : tant qu'il y est, le même scénario ne fait plus
échouer le pipeline. Deux remises à zéro sont à faire, le code puis les données.

**Le code (dépôt GitHub)**

- Un seul correctif à annuler : sur GitHub, ouvrez sa Pull Request fusionnée, cliquez sur
  **Revert**, puis fusionnez cette Pull Request de retour arrière.
- Plusieurs correctifs empilés : remettez les modèles dbt dans leur état d'origine (commit
  `08e61eb`), puis poussez sur `main` par une Pull Request :

  ```powershell
  git checkout main
  git pull
  git checkout -b remise-a-zero
  git checkout 08e61eb -- models
  git rm models/staging/stg_orders__quarantine.sql
  git commit -m "Modèles dbt remis dans leur état d'origine"
  git push -u origin remise-a-zero
  ```

  Le fichier de quarantaine n'existe que si l'agent l'a créé : sans lui, sautez la ligne
  `git rm`.

**Les données (entrepôt)**

Dans Airflow, lancez **simuler_panne** avec `remise_en_etat`, puis le scénario voulu.

Les incidents déjà traités restent dans l'auto-réparateur : supprimez-les depuis la liste
des incidents (cases à cocher, puis **Supprimer**) pour repartir d'une liste vide.

## Dépannage

| Symptôme | Cause | Solution |
| --- | --- | --- |
| `Could not read served logs: 403 Client Error: FORBIDDEN … :8793/log/…` | Version antérieure du `docker-compose.yml` : chaque conteneur avait sa propre clé secrète | `git pull`, puis `docker compose up -d` (les conteneurs sont recréés) |
| Le DAG échoue sur `git clone` (« exit code 128 », ou « clonage impossible ») | Dépôt privé sans jeton | Jeton GitHub *fine-grained* limité à ce dépôt, permission *Contents : Read-only*, dans `PIPELINE_GIT_TOKEN` (`.env`), puis `docker compose up -d` |
| L'auto-réparateur ne voit aucun run | Connecteur Airflow en erreur, ou pipeline non rattaché | **Vérifier** le connecteur ; identifiant du pipeline `jaffle_shop_dbt`, rattaché au connecteur Airflow |

## Arrêter et tout effacer

```powershell
docker compose down          # arrête, garde les données
docker compose down -v       # arrête et efface l'entrepôt et la base d'Airflow
```

## Contenu

| Chemin | Rôle |
| --- | --- |
| `docker-compose.yml`, `airflow/Dockerfile` | Airflow (LocalExecutor) avec dbt 1.9, entrepôt PostgreSQL |
| `airflow/dags/jaffle_shop.py` | DAG `jaffle_shop_dbt` : clone le dépôt puis `dbt run` |
| `airflow/dags/simuler_panne.py` | DAG `simuler_panne` : applique un scénario puis lance le pipeline |
| `warehouse/init/` | schémas `raw` (données brutes en texte), `analytics` (dbt), rôles |
| `models/` | projet dbt : `staging` (contrats appliqués), `marts` (`customers`, `fct_orders`) |
| `scenarios/` | scripts SQL des pannes et de la remise en état |
| `data/` | CSV Jaffle Shop et leur licence |

Tous les scénarios ont été joués contre le vrai dbt sur PostgreSQL : chaque panne fait échouer
`dbt run`, et chaque correctif proposé par l'auto-réparateur le fait réussir.
