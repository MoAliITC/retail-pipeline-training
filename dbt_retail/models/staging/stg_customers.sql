with source as (
    select * from {{ source('raw', 'customers') }}
),

renamed as (
    select
        customer_id,
        initcap(trim(first_name))            as first_name,
        initcap(trim(last_name))             as last_name,
        lower(trim(email))                   as email,
        upper(trim(country))                 as country,
        signup_date,
        first_name || ' ' || last_name       as full_name
    from source
)

select * from renamed
