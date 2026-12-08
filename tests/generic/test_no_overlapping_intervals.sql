{% test no_overlapping_intervals(
    model, partition_column, start_column, end_column
) %}

with intervals as (

    select
        *,
        max({{ end_column }}) over (
            partition by {{ partition_column }}
            order by {{ start_column }}, {{ end_column }}
            rows between unbounded preceding and 1 preceding
        ) as previous_max_end_date

    from {{ model }}

)

select *
from intervals
where {{ start_column }} <= previous_max_end_date

{% endtest %}