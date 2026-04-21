# Retail Analytics Pipeline — 5-Day Training

End-to-end data pipeline you can build, run, and teach. Threads **one business scenario** through all five topics so students see how the pieces connect.

---

## 🏪 Scenario: RetailCo

RetailCo sells products online. Raw operational data lands as CSV files (orders, customers, products). We load it into Snowflake, transform it with dbt into a **star schema** ready for analytics, orchestrate the whole thing with Airflow, and ship changes through a Jenkins CI/CD pipeline.

**Business question the pipeline answers:**
> "What is our total revenue by product category and month, and who are our top customers?"

---

## 🏗 Architecture

```
┌──────────────┐      ┌─────────────────────────────────────┐
│  CSV files   │ ───► │            SNOWFLAKE                │
│ (raw_*.csv)  │      │                                     │
└──────────────┘      │  RAW schema ──► STAGING ──► MARTS   │
                      │  (tables)   (dbt views) (dbt tables)│
                      └─────────────────────────────────────┘
                                       ▲
                                       │ orchestrates
                                ┌──────┴──────┐
                                │   AIRFLOW   │
                                └──────┬──────┘
                                       │ deployed by
                                ┌──────┴──────┐
                                │   JENKINS   │ ◄── Git push
                                └─────────────┘
```

**Target star schema (Day 3):**
```
           ┌─────────────┐
           │  dim_date   │
           └──────┬──────┘
                  │
┌───────────┐     │     ┌─────────────┐
│dim_customer│◄──fct_orders──►│dim_product│
└───────────┘           └─────────────┘
```

---

## ✅ Prerequisites

| Tool | Version | How to get it |
|---|---|---|
| Snowflake | Trial account | https://signup.snowflake.com (30-day free, $400 credit) |
| Python | 3.9+ | python.org |
| dbt-snowflake | 1.7+ | `pip install dbt-snowflake` |
| Airflow | 2.8+ | `pip install apache-airflow==2.8.*` (or use docker-compose) |
| Git | any | git-scm.com |
| Jenkins | 2.4+ LTS | Docker image `jenkins/jenkins:lts` is easiest |

> **Windows note:** Airflow does not officially support Windows. Use **WSL2** or the included **docker-compose** approach for Day 4.

---

## 📁 Project Layout

```
retail-pipeline-training/
├── README.md                    ← you are here
├── data/                        ← Day 1: raw CSVs
│   ├── raw_customers.csv
│   ├── raw_products.csv
│   └── raw_orders.csv
├── snowflake/                   ← Day 1: SQL scripts
│   ├── 01_setup.sql
│   ├── 02_create_raw_tables.sql
│   └── 03_load_sample_data.sql
├── dbt_retail/                  ← Days 2 & 3: dbt project
│   ├── dbt_project.yml
│   ├── packages.yml
│   ├── profiles.yml.example
│   └── models/
│       ├── sources.yml
│       ├── staging/
│       └── marts/
├── airflow/                     ← Day 4: DAG + docker-compose
│   ├── docker-compose.yaml
│   └── dags/retail_pipeline_dag.py
└── ci_cd/                       ← Day 5: Jenkins pipeline
    ├── Jenkinsfile
    └── SETUP.md
```

---

## 📅 Day-by-Day Plan

### Day 1 — Snowflake (foundation)
**Goal:** Understand Snowflake architecture. Create DB, schemas, load raw data.

1. Log in to Snowflake → open a **Worksheet**.
2. Run `snowflake/01_setup.sql` — creates warehouse `RETAIL_WH`, database `RETAIL_DB`, schemas `RAW`, `STAGING`, `MARTS`.
3. Run `snowflake/02_create_raw_tables.sql` — creates `RAW.CUSTOMERS`, `RAW.PRODUCTS`, `RAW.ORDERS`.
4. Run `snowflake/03_load_sample_data.sql` — creates an internal stage, and gives you the `PUT`/`COPY INTO` commands.
   - Alternative: in Snowsight, navigate **Data → RETAIL_DB → RAW → CUSTOMERS → Load Data** and upload `data/raw_customers.csv`.
5. Verify: `SELECT COUNT(*) FROM RETAIL_DB.RAW.ORDERS;` → should return 30.

**Teaching points:**
- Separation of storage, compute, cloud services.
- Virtual warehouses: auto-suspend, auto-resume, scale up vs. out.
- Micro-partitions and columnar storage (why it's fast).
- **Demo Time Travel:** `SELECT * FROM RAW.ORDERS AT(OFFSET => -60);`
- Roles, warehouses, databases — the security/compute/data hierarchy.

---

### Day 2 — dbt (transformations)
**Goal:** Models, DAGs, configs. Transform raw → staging → (tomorrow's) marts.

1. `cd dbt_retail && pip install dbt-snowflake`.
2. Copy `profiles.yml.example` to `~/.dbt/profiles.yml` and fill in your Snowflake creds.
3. `dbt deps` → installs `dbt_utils`.
4. `dbt debug` → verifies the connection.
5. `dbt run --select staging` → builds the three staging **views** in `STAGING` schema.
6. `dbt test` → runs not-null / unique / relationships tests.
7. `dbt docs generate && dbt docs serve` → open the auto-generated DAG in the browser.

**Teaching points:**
- **Sources** vs. **models** vs. **seeds**.
- Materializations: `view` (staging) vs. `table` (marts) vs. `incremental` (mention for later).
- `ref()` and `source()` macros — how dbt builds the DAG.
- `schema.yml` for tests and documentation.
- Jinja templating — show a simple `{{ var() }}` or `{% if %}`.

---

### Day 3 — Modeling (star schema)
**Goal:** Design and build dimensional models.

1. Whiteboard: walk through **star vs. snowflake schema** trade-offs (query simplicity vs. normalization).
2. Identify the **grain** of the fact table: *one row per order line*.
3. Identify dimensions: customer, product, date.
4. Run `dbt run --select marts` → builds:
   - `dim_customer`, `dim_product`, `dim_date` — dimensions
   - `fct_orders` — fact table with foreign keys + measures (`quantity`, `revenue`)
5. Run an analytical query to prove it works:
   ```sql
   SELECT p.category, d.year_month, SUM(f.revenue) AS rev
   FROM MARTS.FCT_ORDERS f
   JOIN MARTS.DIM_PRODUCT p ON f.product_key = p.product_key
   JOIN MARTS.DIM_DATE    d ON f.date_key    = d.date_key
   GROUP BY 1, 2 ORDER BY 2, 1;
   ```

**Teaching points:**
- Surrogate keys (why not just use `customer_id`?) — handles SCDs, decouples from source.
- Grain, additive vs. semi-additive measures.
- When snowflake schema (normalized dims) is actually appropriate.
- Slowly-Changing Dimensions (Type 1 vs. Type 2) — mention, don't implement.

---

### Day 4 — Airflow (orchestration)
**Goal:** Build and schedule a DAG that runs the pipeline daily.

1. `cd airflow && docker-compose up -d` (or use WSL + native Airflow).
2. Open http://localhost:8080 (admin/admin).
3. The DAG `retail_pipeline` should appear — un-pause it.
4. Trigger it manually → watch task graph light up:
   - `check_snowflake_conn` → `dbt_deps` → `dbt_run_staging` → `dbt_run_marts` → `dbt_test` → `notify_success`
5. Change the schedule from `@daily` to `*/10 * * * *` and watch it run every 10 minutes. Revert.

**Teaching points:**
- DAG = Directed Acyclic Graph. Tasks + dependencies, no cycles.
- Operators (BashOperator, PythonOperator, SnowflakeOperator).
- Task dependencies: `a >> b` vs. `a.set_downstream(b)`.
- `schedule_interval`, `start_date`, `catchup` — common foot-guns.
- Idempotency: tasks should be safe to re-run.
- XComs for small data passing between tasks (demo but discourage for big data).

---

### Day 5 — CI/CD (ship it)
**Goal:** Push a dbt change → Jenkins auto-tests + deploys to Snowflake.

1. `git init` in `dbt_retail/`, push to a GitHub repo.
2. Spin up Jenkins: `docker run -p 8080:8080 -p 50000:50000 -v jenkins_home:/var/jenkins_home jenkins/jenkins:lts`.
3. Install plugins: Git, Pipeline, Credentials Binding.
4. Store Snowflake creds in Jenkins **Credentials** (see `ci_cd/SETUP.md`).
5. Create a **Multibranch Pipeline** pointing at your repo — it auto-discovers `Jenkinsfile`.
6. Workflow:
   - **Pull request** → Jenkins runs `dbt compile` + `dbt test` against a CI schema. ❌ blocks merge on failure.
   - **Merge to `main`** → Jenkins runs `dbt run` + `dbt test` against `PROD` schema. ✅ deployed.

**Teaching points:**
- Why a **CI schema** (not prod) for PR builds: isolation, safety.
- Secrets management — never commit `profiles.yml`.
- "State-aware" CI with `dbt run --select state:modified+` (mention, optional).
- Blue/green or slim-ci strategies for large projects.
- The full loop: developer writes SQL → git push → tests → deploy → Airflow picks up new models on next run.

---

## 🧑‍🏫 Teacher tips

- **Before each day**, run the pipeline end-to-end yourself so you know the exact commands and expected output.
- **Break things on purpose** in front of students: drop a column in a staging model that a mart depends on → watch `dbt test` catch it. Great learning moment.
- **Have students write one model themselves** on Day 2 (e.g., `dim_order_status`) — muscle memory beats slides.
- Keep a "parking lot" for advanced questions (incremental models, snapshots, Iceberg tables, Airflow sensors, Terraform) so you don't get derailed.

---

## 🚀 Quick sanity check (run before Day 1)

```bash
python --version           # 3.9+
dbt --version              # dbt-snowflake 1.7+
docker --version           # for Airflow & Jenkins
git --version
```

If all four work, you're ready. Good luck!
