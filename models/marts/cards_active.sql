{{
    config(
        materialized='table'
    )
}}

with cards as (
    select *
    from {{ ref('fct_cards') }}
),

accounts as (
    select *
    from {{ ref('dim_accounts') }}
),

card_creation as (
    select
        card_id,
        account_id,
        min(start_date) as card_created_date
    from cards
    group by all
),

valid_cards as (
    select distinct
        c.card_id,
        c.account_id,
        c.card_created_date
    from card_creation c
    join accounts a
    on c.account_id = a.account_id
    and c.card_created_date between a.status_start_date and a.status_end_date
    and a.is_account_active = true
),

card_account_closure as (
    select
        c.card_id,
        c.account_id,
        min(a.status_start_date) as account_closed_date
    from valid_cards c
    left join accounts a
    on c.account_id = a.account_id
    and a.is_account_active = false
    and a.status_start_date >= c.card_created_date
    group by all
),

corrected_cards as (
    select
        c.card_status_key,
        c.card_id,
        c.account_id,
        c.customer,
        c.start_date as effective_from,
        case
            when a.account_closed_date <= c.end_date then dateadd(day, -1, a.account_closed_date)
            else c.end_date
        end as effective_to,
        coalesce(a.account_closed_date <= c.end_date, false) as is_effective_to_inferred
    from cards c
    join card_account_closure a
    on c.card_id = a.card_id
    and c.account_id = a.account_id
    where c.is_active = true
)

select *
from corrected_cards
where effective_from <= effective_to