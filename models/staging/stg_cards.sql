{% set last_n_days = var('last_n_days', 3) %}

with cards as (
    select
        {{ dbt_utils.generate_surrogate_key(['card_id', 'start_date', 'card_status']) }} as card_status_key,
        card_id,
        end_date,
        start_date,
        card_status,
        case
            when end_date = '2100-01-03' then true
            else false
        end as is_current,
        case
            when lower(card_status) in ('card ok', 'card no renewal', 'card blocked') then true
            else false
        end as is_active,
        customer,
        lower(trim(account_id::varchar)) as account_id,
        loaded_at
    from {{ source('demo', 'ae_case_cards') }}

    {% if not var('initial_load', false) %}
    where loaded_at::date >= dateadd(day, -{{ last_n_days }}, current_date())
    {% endif %}

    qualify row_number() over(partition by card_status_key order by end_date desc) = 1
)

select *
from cards
