"""
Example ETL pipeline: fetch public data → transform → write to S3.

Replace the extract/transform/load functions with your own logic.
"""
from __future__ import annotations

import json
import logging
from datetime import datetime, timedelta

import boto3
import pandas as pd
import requests

from airflow.decorators import dag, task
from airflow.models import Variable

log = logging.getLogger(__name__)

DEFAULT_ARGS = {
    "owner": "data-engineering",
    "retries": 2,
    "retry_delay": timedelta(minutes=5),
    "email_on_failure": False,
}


@dag(
    dag_id="example_etl_pipeline",
    description="Fetch public data, transform it, write to S3",
    schedule="@daily",
    start_date=datetime(2024, 1, 1),
    catchup=False,
    tags=["example", "etl"],
    default_args=DEFAULT_ARGS,
)
def example_etl_pipeline():

    @task()
    def extract() -> list[dict]:
        """Pull the latest 10 posts from the JSONPlaceholder API."""
        url = "https://jsonplaceholder.typicode.com/posts"
        response = requests.get(url, timeout=30)
        response.raise_for_status()
        data = response.json()[:10]
        log.info("Extracted %d records", len(data))
        return data

    @task()
    def transform(raw: list[dict]) -> list[dict]:
        """Normalise field names and add a processed_at timestamp."""
        df = pd.DataFrame(raw)
        df.columns = [col.lower().replace(" ", "_") for col in df.columns]
        df["processed_at"] = datetime.utcnow().isoformat()
        df["title_word_count"] = df["title"].str.split().str.len()
        log.info("Transformed %d records", len(df))
        return df.to_dict(orient="records")

    @task()
    def load(records: list[dict], **context) -> None:
        """Write transformed records to S3 as newline-delimited JSON."""
        bucket = Variable.get("s3_data_bucket", default_var=None)
        if not bucket:
            log.warning("s3_data_bucket Variable not set — skipping S3 write")
            log.info("Sample output:\n%s", json.dumps(records[:2], indent=2))
            return

        ds = context["ds"]
        key = f"example_pipeline/date={ds}/data.jsonl"
        body = "\n".join(json.dumps(r) for r in records)

        s3 = boto3.client("s3")
        s3.put_object(Bucket=bucket, Key=key, Body=body.encode())
        log.info("Wrote %d records to s3://%s/%s", len(records), bucket, key)

    raw = extract()
    transformed = transform(raw)
    load(transformed)


example_etl_pipeline()
