"""Pipeline Jaffle Shop : `dbt run` sur l'entrepôt, avec le code du dépôt pipeline-etl.

Le code est cloné depuis GitHub à chaque run : quand l'auto-réparateur fait fusionner un
correctif puis relance ce DAG, c'est la version corrigée qui s'exécute. Sans PIPELINE_GIT_URL,
le dossier local monté dans le conteneur est utilisé.
"""

from datetime import datetime

from airflow import DAG
from airflow.operators.bash import BashOperator

FETCH_AND_RUN = r"""
set -euo pipefail
work="$(mktemp -d)"
# Copie de travail supprimée à la fin du run, réussi ou non.
trap 'rm -rf -- "$work"' EXIT
if [ -n "${PIPELINE_GIT_URL:-}" ]; then
  if [ -n "${PIPELINE_GIT_TOKEN:-}" ]; then
    # Jeton passé en en-tête HTTP par l'environnement de git : il n'apparaît ni dans l'URL, ni
    # dans la ligne de commande (visible des autres processus), ni dans .git/config du clone.
    basic="$(printf 'x-access-token:%s' "$PIPELINE_GIT_TOKEN" | base64 -w0)"
    export GIT_CONFIG_COUNT=1
    export GIT_CONFIG_KEY_0=http.extraHeader
    export GIT_CONFIG_VALUE_0="Authorization: Basic $basic"
  fi
  if ! GIT_TERMINAL_PROMPT=0 git clone --quiet --depth 1 "$PIPELINE_GIT_URL" "$work/projet"; then
    echo "ERREUR : clonage impossible de ${PIPELINE_GIT_URL}." >&2
    echo "Dépôt privé : renseigner PIPELINE_GIT_TOKEN dans .env (jeton GitHub, Contents : Read)," >&2
    echo "puis docker compose up -d. Ou vider PIPELINE_GIT_URL pour exécuter le dossier local." >&2
    exit 1
  fi
  echo "Code : ${PIPELINE_GIT_URL} @ $(git -C "$work/projet" rev-parse --short HEAD)"
else
  cp -r /opt/airflow/projet "$work/projet"
  echo "Code : dossier local monté"
fi
cd "$work/projet"
/home/airflow/dbt/bin/dbt --no-use-colors run --profiles-dir .
"""

with DAG(
    dag_id="jaffle_shop_dbt",
    description="Modèles dbt Jaffle Shop (staging puis marts) sur l'entrepôt",
    start_date=datetime(2026, 1, 1),
    schedule=None,
    catchup=False,
    tags=["jaffle_shop", "dbt"],
) as dag:
    BashOperator(task_id="dbt_run", bash_command=FETCH_AND_RUN)
