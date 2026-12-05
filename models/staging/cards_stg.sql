
with cards as (
    select
        {{ dbt_utils.generate_surrogate_key(['card_id', 'start_date']) }} as card_status_key,
        card_id,
        end_date,
        start_date,
        card_status,
        customer,
        lower(trim(account_id::varchar)) as account_id,
        loaded_at
    from {{ source('demo', 'ae_case_cards') }}

    qualify row_number() over(partition by card_status_key order by loaded_at desc) = 1
)

select *
from cards