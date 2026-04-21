-- Order fact table.
-- Grain: one row per order line.
-- FK joins -> dim_customer, dim_product, dim_date.
with orders as (
    select * from {{ ref('stg_orders') }}
),

customers as (
    select customer_key, customer_natural_key from {{ ref('dim_customer') }}
),

products as (
    select product_key, product_natural_key, list_price from {{ ref('dim_product') }}
)

select
    {{ dbt_utils.generate_surrogate_key(['o.order_id']) }}     as order_key,
    o.order_id                                                 as order_natural_key,
    c.customer_key,
    p.product_key,
    to_number(to_char(o.order_date, 'YYYYMMDD'))               as date_key,
    o.order_date,
    o.status,
    o.quantity,
    p.list_price,
    (o.quantity * p.list_price)                                as revenue
from orders           o
left join customers   c on o.customer_id = c.customer_natural_key
left join products    p on o.product_id  = p.product_natural_key
