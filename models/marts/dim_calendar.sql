{{
    config(
        materialized='table'
    )
}}

with date_spine as (
    select
        dateadd(
            day,
            row_number() over (order by seq4()) - 1,
            '2000-01-01'::date
        ) as calendar_date
    from table(generator(rowcount => 36525))
),

calendar as (

    select
        calendar_date,
        year(calendar_date) as calendar_year,
        quarter(calendar_date) as calendar_quarter,
        month(calendar_date) as calendar_month,
        monthname(calendar_date) as month_name,
        day(calendar_date) as day_of_month,
        dayofweekiso(calendar_date) as day_of_week,

        date_trunc('month', calendar_date)::date
            as month_start,

        last_day(calendar_date, 'month')
            as month_end,

        calendar_date = last_day(calendar_date, 'month')
            as is_month_end,

        calendar_date = date_trunc('month', calendar_date)
            as is_month_start

    from date_spine

)

select *
from calendar