with events as (
    select * from {{ ref('stg_events') }}
),

asked_and_given as (
    select
        company_id,
        user_id,
        event_type,
        event_at,
        lead(event_at) over(partition by company_id, user_id order by event_at) as next_event_at,
        lead(event_type) over(partition by company_id, user_id order by event_at) as next_event_type
    from events
    where event_type in ('consent.asked', 'consent.given')
)

select
    company_id,
    user_id,
    event_at as asked_at,
    next_event_at as given_at,
    extract(epoch from (next_event_at - event_at)) as seconds_to_consent
from asked_and_given
where event_type = 'consent.asked' 
  and next_event_type = 'consent.given'
