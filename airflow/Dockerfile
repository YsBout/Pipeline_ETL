# Airflow 2.10 avec dbt dans un environnement à part (ses dépendances ne gênent pas Airflow)
# et git pour récupérer le code du pipeline à chaque run.
FROM apache/airflow:2.10.5-python3.12

USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends git \
 && rm -rf /var/lib/apt/lists/*

USER airflow
RUN python -m venv /home/airflow/dbt \
 && /home/airflow/dbt/bin/pip install --no-cache-dir "dbt-core==1.9.4" "dbt-postgres==1.9.0"
