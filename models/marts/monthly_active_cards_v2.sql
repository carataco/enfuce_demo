{{
    config(
        materialized='table'
    )
}}

with cards as (
    select *
    from {{ ref('cards_active') }}
),

months as (
    select
        month_start,
        month_end
    from {{ ref('dim_calendar') }}
    where is_month_end = true
    and month_end < current_date()
),

customers as (
    select
        customer,
        min(start_date) as customer_first_date
    from {{ ref('fct_cards') }}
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
    and c.effective_from <= m.month_end
    and c.effective_to >= m.month_start
    group by all
)

select *
from monthly_active_cards