{{ config(materialized='table') }}

with cards as (

    select *
    from {{ ref('cards_active') }}

),

card_events as (
    select
        customer,
        date_trunc('month', effective_from)::date as invoice_month,
        1 as card_change
    from cards
    union all
    select
        customer,
        date_trunc('month', dateadd(day, 1, effective_to))::date as invoice_month,
        -1 as card_change
    from cards
),

monthly_changes as (
    select
        customer,
        invoice_month,
        sum(card_change) as net_change
    from card_events
    group by all
),

customers as (
    select
        customer,
        min(start_date) as customer_first_date
    from {{ ref('fct_cards') }}
    where customer is not null
    group by customer
),

months as (
    select
        month_start,
        month_end
    from {{ ref('dim_calendar') }}
    where is_month_end = true
    and month_end < current_date()
),

customer_months as (
    select
        m.month_start as invoice_month,
        c.customer
    from months m
    inner join customers c
        on m.month_end >= c.customer_first_date
),

monthly_balances as (
    select
        cm.invoice_month,
        cm.customer,
        coalesce(mc.net_change, 0) as net_change
    from customer_months cm
    left join monthly_changes mc
        on cm.invoice_month = mc.invoice_month
        and cm.customer = mc.customer
)

select
    invoice_month,
    customer,
    sum(net_change) over (partition by customer order by invoice_month rows between unbounded preceding and current row) as active_cards
from monthly_balances