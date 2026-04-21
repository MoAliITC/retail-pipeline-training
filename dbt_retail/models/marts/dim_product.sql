-- Product dimension.
-- Grain: one row per product.
with stg as (
    select * from {{ ref('stg_products') }}
)

select
    {{ dbt_utils.generate_surrogate_key(['product_id']) }} as product_key,
    product_id     as product_natural_key,
    product_name,
    category,
    price          as list_price
from stg
