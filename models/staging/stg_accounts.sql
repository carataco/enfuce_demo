
with accounts as (
    select 
        {{ dbt_utils.generate_surrogate_key(['account_id', 'start_date', 'account_status']) }} as account_status_key,
        lower(trim(account_id::varchar)) as account_id,
        end_date as status_end_date,
        start_date as status_start_date,
        account_status,
        case
            when end_date = '2100-01-04' then true
            else false
        end as is_current,
        case
            when lower(account_status) = 'account ok' then true
            when lower(account_status) = 'account closed' then false
            else null
        end as is_account_active,
        loaded_at
    from {{ source('demo', 'ae_case_contracts') }}

    qualify row_number() over(partition by account_status_key order by end_date desc) = 1
)

select *
from accounts