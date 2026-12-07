{% set last_n_days = var('last_n_days', 3) %}

{{
    config(
        materialized='incremental',
        unique_key = 'card_status_key',
        merge_update_columns = ['end_date', 'is_active', 'customer'],
    )
}}


with cards as (
    select 
        card_status_key,
        card_id,
        start_date,
        end_date,
        is_active,
        card_status,
        customer,
        account_id,
        loaded_at,
        current_timestamp() as dbt_updated_at
    from {{ ref('stg_cards') }}

)

select *
from cards

{% if is_incremental() %}
where loaded_at::date >  dateadd(day, -{{ last_n_days }}, current_date())
and card_status_key not in (select card_status_key from {{ this }})
{% endif %}