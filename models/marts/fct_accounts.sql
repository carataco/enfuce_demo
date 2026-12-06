
{{
    config(
        materialized='table'
    )
}}

with accounts as (
    select 
        account_status_key,
        account_id,
        status_start_date,
        status_end_date,
        account_status,
        is_current,
        is_account_active,
        loaded_at,
        current_timestamp() as dbt_updated_at
    from {{ ref('stg_accounts') }}

)

select *
from accounts