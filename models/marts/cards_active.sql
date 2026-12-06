{{
    config(
        materialized='table'
    )
}}

with accounts_closed as (
    select account_id, status_start_date as account_status_start_date
    from {{ ref('dim_accounts') }}
    where is_account_active = false
),

all_cards as (
    select card_id, account_id, min(start_date) as card_first_start_date, max(start_date) as card_last_start_date
    from {{ ref('fct_cards') }}
    group by all
),

cards_not_closed_w_account_closed as (
    select card_id, account_id, min(start_date) as card_first_start_date, max(start_date) as card_last_start_date
    from {{ ref('fct_cards') }}
    where card_id not in (select card_id from {{ ref('fct_cards') }} where is_active = false) -- cards that were never closed
    and account_id in (select account_id from accounts_closed) -- cards were the account was closed
    group by all
),

cards_effective_to_boundary as (
    select
        c.card_id,
        c.account_id,
        c.card_first_start_date as effective_from,
        c.card_last_start_date,
        a.account_status_start_date as effective_to,
        true as is_effective_to_inferred
    from cards_not_closed_w_account_closed c
    join accounts_closed a
    on c.account_id = a.account_id
    -- where account_status_start_date > card_first_start_date -- filter out accounts that closed before the card was activated
    qualify row_number() over(partition by a.account_id order by account_status_start_date asc) = 1
),

unioned_cards as (
    select
        card_id,
        account_id,
        effective_from,
        effective_to,
        is_effective_to_inferred
    from cards_effective_to_boundary
    union all
    select
        card_id,
        account_id,
        card_first_start_date as effective_from,
        card_last_start_date as effective_to,
        false as is_effective_to_inferred
    from all_cards
    where card_id not in (select card_id from cards_effective_to_boundary)
)

select *
from unioned_cards
order by effective_from desc