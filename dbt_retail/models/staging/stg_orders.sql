with source as (
    select * from {{ source('raw', 'orders') }}
),

renamed as (
    select
        order_id,
        customer_id,
        product_id,
        quantity,
        order_date,
        lower(trim(status)) as status
    from source
)

select * from renamed
