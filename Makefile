.PHONY: build down shell seed dbt-run dbt-debug

build:
	docker compose up -d --build

ingest:
	docker compose exec analytics-env python scripts/ingest_data.py

down:
	docker compose down

shell:
	docker compose exec analytics-env bash

seed:
	docker compose exec analytics-env bash -c "cd dbt_project && dbt seed --profiles-dir ../profiles"

dbt-run:
	docker compose exec analytics-env bash -c "cd dbt_project && dbt run --profiles-dir ../profiles"

dbt-debug:
	docker compose exec analytics-env bash -c "cd dbt_project && dbt debug --profiles-dir ../profiles"
