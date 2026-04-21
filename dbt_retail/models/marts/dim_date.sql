-- Date dimension, generated from a range var set in dbt_project.yml.
-- Grain: one row per calendar day.
{% set start_date = var('dim_date_start') %}
{% set end_date   = var('dim_date_end') %}

with bounds as (
    select
        to_date('{{ start_date }}') as start_dt,
        to_date('{{ end_date }}')   as end_dt
),

day_count as (
    select datediff('day', start_dt, end_dt) + 1 as n_days, start_dt from bounds
),

calendar as (
    select
        dateadd('day', seq4(), (select start_dt from day_count)) as date_day
    from table(generator(rowcount => (select n_days from day_count)))
)

select
    to_number(to_char(date_day, 'YYYYMMDD'))       as date_key,
    date_day,
    extract(year  from date_day)                   as year,
    extract(month from date_day)                   as month,
    extract(day   from date_day)                   as day_of_month,
    to_char(date_day, 'YYYY-MM')                   as year_month,
    dayname(date_day)                              as day_name,
    monthname(date_day)                            as month_name,
    extract(quarter from date_day)                 as quarter,
    case when dayofweekiso(date_day) in (6,7)
         then true else false end                  as is_weekend
from calendar
