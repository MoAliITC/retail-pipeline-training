-- Customer dimension.
-- Grain: one row per customer. Surrogate key = customer_key.
with stg as (
    select * from {{ ref('stg_customers') }}
)

select
    {{ dbt_utils.generate_surrogate_key(['customer_id']) }} as customer_key,
    customer_id       as customer_natural_key,
    first_name,
    last_name,
    full_name,
    email,
    country,
    signup_date
from stg
