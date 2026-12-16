"""
DAG integrity tests — run in CI to catch import errors and enforce conventions
before any code reaches the Airflow scheduler.
"""
import os
import pytest
from airflow.models import DagBag

DAGS_DIR = os.path.join(os.path.dirname(__file__), "..", "dags")


@pytest.fixture(scope="module")
def dag_bag():
    return DagBag(dag_folder=DAGS_DIR, include_examples=False)


def test_no_import_errors(dag_bag):
    assert dag_bag.import_errors == {}, (
        f"DAG import errors:\n"
        + "\n".join(f"  {k}: {v}" for k, v in dag_bag.import_errors.items())
    )


def test_dags_present(dag_bag):
    assert len(dag_bag.dags) > 0, "No DAGs found — check DAGS_DIR path"


def test_all_dags_have_tags(dag_bag):
    for dag_id, dag in dag_bag.dags.items():
        assert dag.tags, f"DAG '{dag_id}' has no tags — add at least one tag"


def test_all_dags_have_owner(dag_bag):
    for dag_id, dag in dag_bag.dags.items():
        owner = dag.default_args.get("owner", "")
        assert owner and owner != "airflow", (
            f"DAG '{dag_id}' uses the default 'airflow' owner — set a team name"
        )


def test_catchup_disabled_for_scheduled_dags(dag_bag):
    for dag_id, dag in dag_bag.dags.items():
        if dag.schedule_interval not in (None, "@once"):
            assert not dag.catchup, (
                f"DAG '{dag_id}' has catchup=True — disable it or justify it"
            )
