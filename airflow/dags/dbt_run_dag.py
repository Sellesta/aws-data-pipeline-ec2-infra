"""
dbt pipeline: deps → compile → run → test.

Expects the dbt project to be mounted at /opt/airflow/dbt inside the container.
Set the Airflow Variable `dbt_target` to override the default target (e.g. "prod").
"""
from __future__ import annotations

from datetime import datetime, timedelta
from pathlib import Path

from airflow.decorators import dag
from airflow.operators.bash import BashOperator
from airflow.models import Variable

DBT_DIR = Path("/opt/airflow/dbt")
PROFILES_DIR = DBT_DIR

DEFAULT_ARGS = {
    "owner": "data-engineering",
    "retries": 1,
    "retry_delay": timedelta(minutes=3),
    "email_on_failure": False,
}


@dag(
    dag_id="dbt_run",
    description="Run the full dbt pipeline (deps → compile → run → test)",
    schedule="@daily",
    start_date=datetime(2024, 1, 1),
    catchup=False,
    tags=["dbt", "transform"],
    default_args=DEFAULT_ARGS,
)
def dbt_run():
    base_cmd = f"cd {DBT_DIR} && dbt --no-use-colors"
    target = "{{ var.value.get('dbt_target', 'dev') }}"
    flags = f"--profiles-dir {PROFILES_DIR} --target {target}"

    deps = BashOperator(
        task_id="dbt_deps",
        bash_command=f"{base_cmd} deps {flags}",
    )

    compile_ = BashOperator(
        task_id="dbt_compile",
        bash_command=f"{base_cmd} compile {flags}",
    )

    run = BashOperator(
        task_id="dbt_run",
        bash_command=f"{base_cmd} run {flags}",
    )

    test = BashOperator(
        task_id="dbt_test",
        bash_command=f"{base_cmd} test {flags}",
    )

    deps >> compile_ >> run >> test


dbt_run()
