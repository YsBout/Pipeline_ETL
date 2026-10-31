"""Simulation de pannes : modifie les données brutes de l'entrepôt comme le ferait un
fournisseur, puis lance le pipeline jaffle_shop_dbt, qui échoue. Choisir le scénario dans
« Trigger DAG w/ config ». `remise_en_etat` remet les données d'origine.
"""

import os
from datetime import datetime
from pathlib import Path

import psycopg2
from airflow import DAG
from airflow.models.param import Param
from airflow.operators.python import PythonOperator
from airflow.operators.trigger_dagrun import TriggerDagRunOperator

SCENARIOS = Path("/opt/airflow/projet/scenarios")
CHOICES = [
    "colonne_renommee",
    "valeurs_nulles",
    "doublons",
    "format_date",
    "format_nombre",
    "valeur_aberrante",
    "remise_en_etat",
]


def inject(scenario: str) -> None:
    if scenario not in CHOICES:
        raise ValueError(f"scénario inconnu : {scenario}")
    with psycopg2.connect(os.environ["ENTREPOT_ADMIN_URL"]) as conn, conn.cursor() as cur:
        # Toujours repartir des données d'origine : un seul scénario actif à la fois.
        cur.execute((SCENARIOS / "remise_en_etat.sql").read_text(encoding="utf-8"))
        if scenario != "remise_en_etat":
            cur.execute((SCENARIOS / f"{scenario}.sql").read_text(encoding="utf-8"))
    print(f"Scénario appliqué : {scenario}")


with DAG(
    dag_id="simuler_panne",
    description="Injecte une panne dans les données brutes puis lance jaffle_shop_dbt",
    start_date=datetime(2026, 1, 1),
    schedule=None,
    catchup=False,
    params={"scenario": Param("colonne_renommee", type="string", enum=CHOICES)},
    tags=["jaffle_shop", "simulation"],
) as dag:
    injecter = PythonOperator(
        task_id="injecter",
        python_callable=inject,
        op_kwargs={"scenario": "{{ params.scenario }}"},
    )
    lancer = TriggerDagRunOperator(task_id="lancer_pipeline", trigger_dag_id="jaffle_shop_dbt")
    injecter >> lancer
