with source as (
    select * from {{ source('raw', 'products') }}
),

renamed as (
    select
        product_id,
        trim(product_name) as product_name,
        trim(category)     as category,
        price
    from source
)

select * from renamed
