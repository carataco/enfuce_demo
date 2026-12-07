{{
    config(
        materialized='table'
    )
}}

with cards as (
    select *
    from {{ ref('cards_active') }}
),

reporting_boundary as (
    select
        min(start_date) as reporting_start_date
    from {{ ref('fct_cards') }}
),

months as (
    select
        month_start,
        month_end
    from {{ ref('dim_calendar') }}
    cross join reporting_boundary

    where is_month_end = true
    and month_end >= reporting_start_date
    and month_end < current_date()
),

customers as (
    select
        customer,
        min(start_date) as customer_first_date
    from {{ ref('fct_cards') }}
    where customer is not null
    group by customer
),

monthly_active_cards as (
    select
        m.month_start as invoice_month,
        cu.customer,
        count(distinct c.card_id) as active_cards
    from months m
    join customers cu
        on m.month_end >= cu.customer_first_date
    left join cards c
        on cu.customer = c.customer
        and m.month_end between
            c.effective_from and c.effective_to
    group by all
)

select *
from monthly_active_cards