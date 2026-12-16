"""
Great Expectations validation DAG.

Runs the `example_checkpoint` defined in great_expectations/checkpoints/.
Add more checkpoints and tasks as your data quality suite grows.
"""
from __future__ import annotations

import logging
from datetime import datetime, timedelta
from pathlib import Path

from airflow.decorators import dag, task
from airflow.exceptions import AirflowException

log = logging.getLogger(__name__)

GE_ROOT = Path("/opt/airflow/great_expectations")

DEFAULT_ARGS = {
    "owner": "data-quality",
    "retries": 0,
    "email_on_failure": False,
}


@dag(
    dag_id="ge_data_validation",
    description="Run Great Expectations checkpoints to enforce data quality",
    schedule="@daily",
    start_date=datetime(2024, 1, 1),
    catchup=False,
    tags=["great-expectations", "data-quality"],
    default_args=DEFAULT_ARGS,
)
def ge_data_validation():

    @task()
    def run_checkpoint(checkpoint_name: str) -> None:
        try:
            import great_expectations as gx

            context = gx.get_context(context_root_dir=str(GE_ROOT))
            result = context.run_checkpoint(checkpoint_name=checkpoint_name)

            if not result.success:
                failed = [
                    k for k, v in result.run_results.items()
                    if not v["validation_result"].success
                ]
                raise AirflowException(
                    f"Checkpoint '{checkpoint_name}' failed. "
                    f"Failed validations: {failed}"
                )

            log.info("Checkpoint '%s' passed.", checkpoint_name)

        except ModuleNotFoundError:
            log.warning(
                "great_expectations not installed — skipping validation. "
                "Add it to requirements.txt to enable."
            )

    run_checkpoint.override(task_id="validate_example")(
        checkpoint_name="example_checkpoint"
    )


ge_data_validation()
