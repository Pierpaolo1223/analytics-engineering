# SOLUTION.md - Consent Management Analytics Pipeline

This document outlines the architecture, execution steps, and key findings of the data pipeline developed for the consent management engineering challenge.

---

## 🚀 How to Run the Solution

### Prerequisites & Dependencies
The solution is fully containerized using Docker. However, to support data ingestion and dependency checks within the isolated environment, the following dependencies were added to the `Dockerfile`:
* **System Dependencies:** `git` (required by `dbt` to manage external packages and internal path validations).
* **Python Libraries:** `pandas` and `pyarrow` (optimized file scanning and chunk-reading for CSV/Parquet formats), `sqlalchemy` and `psycopg2-binary` (stable engine connectivity to PostgreSQL).

### Step-by-Step Execution

1. **Build and Start the Environment:**
   Compile the updated Docker container with the new libraries and launch the services:
   ```bash
   make build
   ```

2. **Execute Data Ingestion (Python):**
   Run the Python script to extract raw data from the `input/` directories and load them into PostgreSQL:
   ```bash
   make ingest
   ```

3. **Run the dbt Transformation Pipeline:**
   Compile and execute the analytical dbt models:
   ```bash
   make dbt-run
   ```

4. **Verify the Connection & State (Optional):**
   To test the database health status within dbt:
   ```bash
   make dbt-debug
   ```

### Example Verification Query
To check the final analytical layer directly from the PostgreSQL instance, run:
```bash
docker compose exec db psql -U ae_interview -d analytics_db -c "SELECT company_id, company_industry, total_extrapolated_events, consent_conversion_rate_percentage FROM main.fct_company_performance LIMIT 5;"
```

---

## 🛠 Data Quality Observations & Handling

During development, several real-world data discrepancies were encountered and handled:

1. **Case Sensitivity & Double Quoting:** Raw column names from source files came in strict UPPERCASE (`PUBLIC_API_KEY`, `EVENT_ID`, `TYPE`). Standard ingestion into PostgreSQL often causes friction with dbt lowercase assumptions.
   * *Handling:* Forced `.columns = df.columns.str.lower()` inside the Pandas script before loading to ensure a seamless, non-quoted schema interface for SQL development.
2. **Incomplete Documentation on Schema Mappings:** The challenge description assumed a `company_name` and an explicit `id` column in the country dataset. The actual file contained `PUBLIC_API_KEY` and split industry representations (`INDUSTRY_BACK` / `INDUSTRY_FRONT`).
   * *Handling:* Adjusted `stg_companies.sql` to map `public_api_key` as `company_id` to enforce proper relational integrity with the events table.
3. **Nested Path Scanning:** The event files were split under `input/events/csv/` and nested directories.
   * *Handling:* Programmed the Python utility to scan recursively using `glob.glob("...", recursive=True)`.

---

## 🏗 Architecture Decisions

### Ingestion Strategy: Pure ELT (Extract-Load-Transform)
Rather than performing joins, intense schema validation, or business aggregations inside Python, a strict ELT methodology was implemented. Python was used as a lightweight transport vehicle to dump raw tables (`raw_companies`, `raw_events`) into the database. 100% of the analytical logic was intentionally decoupled and passed down to **dbt**.
* *Trade-off:* While tools like Polars can process structures fast in memory, the main bottleneck is database write-speed. Pandas was selected due to its legacy stability with SQLAlchemy dialects, reducing the footprint of system packages needed in a slim Docker environment.

### dbt Model Organization
The dbt project is strictly organized to honor engineering modularity:
* **Staging Layer (`models/staging/`):** Direct 1-to-1 relationship with source tables. It renames fields, enforces basic datatypes (casts), and explicitly handles the **Event Sampling Extrapolation** formula (`1.0 / rate`).
* **Intermediate Layer (`models/intermediate/`):** Implements stateful business logic. Contains `int_consent_duration.sql` which pairs `consent.asked` and `consent.given` events using SQL `LEAD()` window functions partitioned by `company_id` and `user_id`.
* **Mart Layer (`models/marts/`):** The final wide analytics-ready grain (`fct_company_performance.sql`). It joins staging and intermediate models to expose aggregated core business metrics.

---

## 📊 Key Insights (Derived from Data)

1. **Volume Distortions via Sampling:** Looking at raw volumes vs. extrapolated volumes shows huge variances. Companies tracking user consent via lower sampling rates (e.g., `rate = 0.03`) would be heavily underreported without the `1.0 / rate` multiplier, which successfully normalized true operational visibility.
2. **Consent Friction Points:** The average duration between a consent prompt (`consent.asked`) and compliance response (`consent.given`) acts as a primary UX benchmark. Shorter duration averages heavily correlate with specific industry groups, potentially highlighting differences between aggressive UI patterns vs. standard banner implementations.
3. **Opt-in Status Distributions:** Aggregating granular statuses reveals whether user bases prefer full opt-in configurations over empty/partial states, driving key monetization insights per geographic region.

---

## ⚠️ Caveats & Notes
* **Database Default Schema:** Due to standard Python-to-Postgres mechanics, tables were targeted to the `public` schema for ingestion safety, whilst dbt generates the clean transformed layers inside the `main` schema as requested by targets.
* **User/Session Boundaries:** The intermediate duration calculation assumes that a subsequent `consent.given` directly follows a `consent.asked` for that unique user. If an infrastructure bug creates orphaned events, they are naturally filtered out by the inner criteria of the window join.
