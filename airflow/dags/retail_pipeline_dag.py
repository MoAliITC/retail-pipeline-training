"""
Day 4 - Airflow DAG for the Retail Analytics pipeline.

Schedule: daily at 06:00 UTC.
Flow:
    check_snowflake_conn >> dbt_deps >> dbt_run_staging
                                    >> dbt_run_marts
                                    >> dbt_test
                                    >> notify_success

Prerequisites (set inside Airflow UI -> Admin -> Variables / Connections):
  - Connection `snowflake_default` of type `snowflake`
  - Variable `DBT_PROJECT_DIR`  = /opt/airflow/dbt_retail
  - Variable `DBT_PROFILES_DIR` = /opt/airflow/dbt_retail
"""

from datetime import datetime, timedelta
from airflow import DAG
from airflow.operators.bash import BashOperator
from airflow.operators.empty import EmptyOperator
from airflow.models import Variable

# Snowflake provider is optional - fall back to a no-op if it's not installed,
# so the DAG still parses in a bare Airflow install during class.
try:
    from airflow.providers.snowflake.operators.snowflake import SnowflakeOperator
    HAS_SNOWFLAKE = True
except ImportError:
    HAS_SNOWFLAKE = False


DBT_PROJECT_DIR  = Variable.get("DBT_PROJECT_DIR",  default_var="/opt/airflow/dbt_retail")
DBT_PROFILES_DIR = Variable.get("DBT_PROFILES_DIR", default_var="/opt/airflow/dbt_retail")

default_args = {
    "owner": "data-eng",
    "retries": 2,
    "retry_delay": timedelta(minutes=5),
    "email_on_failure": False,
}

with DAG(
    dag_id="retail_pipeline",
    description="Daily Retail Analytics transform: Snowflake + dbt",
    default_args=default_args,
    start_date=datetime(2025, 1, 1),
    schedule="0 6 * * *",   # daily at 06:00 UTC
    catchup=False,
    max_active_runs=1,
    tags=["training", "dbt", "snowflake"],
) as dag:

    # -------- 1. Smoke-test the Snowflake connection --------
    if HAS_SNOWFLAKE:
        check_snowflake_conn = SnowflakeOperator(
            task_id="check_snowflake_conn",
            snowflake_conn_id="snowflake_default",
            sql="SELECT CURRENT_VERSION();",
        )
    else:
        check_snowflake_conn = EmptyOperator(task_id="check_snowflake_conn")

    # -------- 2. Install dbt packages --------
    dbt_deps = BashOperator(
        task_id="dbt_deps",
        bash_command=f"cd {DBT_PROJECT_DIR} && dbt deps --profiles-dir {DBT_PROFILES_DIR}",
    )

    # -------- 3. Build staging views --------
    dbt_run_staging = BashOperator(
        task_id="dbt_run_staging",
        bash_command=(
            f"cd {DBT_PROJECT_DIR} && "
            f"dbt run --select staging --profiles-dir {DBT_PROFILES_DIR} --target prod"
        ),
    )

    # -------- 4. Build mart tables (star schema) --------
    dbt_run_marts = BashOperator(
        task_id="dbt_run_marts",
        bash_command=(
            f"cd {DBT_PROJECT_DIR} && "
            f"dbt run --select marts --profiles-dir {DBT_PROFILES_DIR} --target prod"
        ),
    )

    # -------- 5. Run all dbt tests --------
    dbt_test = BashOperator(
        task_id="dbt_test",
        bash_command=(
            f"cd {DBT_PROJECT_DIR} && "
            f"dbt test --profiles-dir {DBT_PROFILES_DIR} --target prod"
        ),
    )

    # -------- 6. Success marker --------
    notify_success = EmptyOperator(task_id="notify_success")

    (
        check_snowflake_conn
        >> dbt_deps
        >> dbt_run_staging
        >> dbt_run_marts
        >> dbt_test
        >> notify_success
    )
