.PHONY: help up-local up-prod down logs shell test lint dbt-run dbt-test ge-check tf-init tf-plan tf-apply tf-destroy fernet-key

help:
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

# ── Local dev ─────────────────────────────────────────────────────────────────
up-local: ## Start Airflow locally with built-in Postgres
	docker compose --profile local up --build -d

up-prod: ## Start Airflow (expects RDS via .env)
	docker compose up --build -d

down: ## Stop all services
	docker compose --profile local --profile flower down

logs: ## Tail all service logs
	docker compose logs -f

shell: ## Open bash in the webserver container
	docker compose exec airflow-webserver bash

# ── Testing & linting ─────────────────────────────────────────────────────────
test: ## Run DAG integrity tests
	docker compose exec airflow-webserver pytest /opt/airflow/dags/../tests -v

lint: ## Lint DAGs with flake8
	docker compose exec airflow-webserver flake8 /opt/airflow/dags --max-line-length=120

# ── dbt ───────────────────────────────────────────────────────────────────────
dbt-run: ## Run dbt models
	docker compose exec airflow-webserver bash -c "cd /opt/airflow/dbt && dbt run --profiles-dir ."

dbt-test: ## Run dbt tests
	docker compose exec airflow-webserver bash -c "cd /opt/airflow/dbt && dbt test --profiles-dir ."

dbt-compile: ## Compile dbt project (no DB required)
	docker compose exec airflow-webserver bash -c "cd /opt/airflow/dbt && dbt compile --profiles-dir ."

# ── Great Expectations ────────────────────────────────────────────────────────
ge-check: ## Run the example GE checkpoint
	docker compose exec airflow-webserver bash -c "cd /opt/airflow && great_expectations checkpoint run example_checkpoint"

# ── Terraform ─────────────────────────────────────────────────────────────────
ENV ?= dev

tf-init: ## Initialise Terraform (ENV=dev|uat|prod)
	cd terraform && terraform init

tf-plan: ## Show Terraform plan (ENV=dev|uat|prod)
	cd terraform && terraform plan -var-file=envs/$(ENV).tfvars

tf-apply: ## Apply Terraform (ENV=dev|uat|prod)
	cd terraform && terraform apply -var-file=envs/$(ENV).tfvars

tf-destroy: ## Destroy resources (ENV=dev|uat|prod)
	cd terraform && terraform destroy -var-file=envs/$(ENV).tfvars

# ── Utilities ─────────────────────────────────────────────────────────────────
fernet-key: ## Generate a new Fernet key
	python -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
