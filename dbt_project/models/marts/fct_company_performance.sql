with companies as (
    select * from {{ ref('stg_companies') }}
),

events as (
    select * from {{ ref('stg_events') }}
),

consent_duration as (
    select 
        company_id,
        avg(seconds_to_consent) as avg_seconds_to_consent
    from {{ ref('int_consent_duration') }}
    group by 1
),

metrics as (
    select
        company_id,
        count(distinct event_id) as total_raw_events,
        sum(extrapolated_event_count) as total_extrapolated_events,
        
        sum(case when event_type = 'pageview' then extrapolated_event_count else 0 end) as volume_pageview,
        sum(case when event_type = 'consent.asked' then extrapolated_event_count else 0 end) as volume_consent_asked,
        sum(case when event_type = 'consent.given' then extrapolated_event_count else 0 end) as volume_consent_given,
        sum(case when event_type = 'ui.action' then extrapolated_event_count else 0 end) as volume_ui_action,
        
        sum(case when consent_status = 'full opt-in' then extrapolated_event_count else 0 end) as status_full_opt_in,
        sum(case when consent_status = 'partial' then extrapolated_event_count else 0 end) as status_partial,
        sum(case when consent_status = 'empty' or consent_status is null then extrapolated_event_count else 0 end) as status_empty,
        
        count(distinct event_country) as geographic_reach_countries
        
    from events
    group by 1
)


select
    c.company_id,
    c.company_industry,
    c.company_headquarters_country,
    
    m.total_raw_events,
    m.total_extrapolated_events,
    m.volume_pageview,
    m.volume_consent_asked,
    m.volume_consent_given,
    m.volume_ui_action,
    
    case 
        when m.volume_consent_asked > 0 then (m.volume_consent_given / m.volume_consent_asked) * 100
        else 0
    end as consent_conversion_rate_percentage,
    
    m.status_full_opt_in,
    m.status_partial,
    m.status_empty,
    
    coalesce(d.avg_seconds_to_consent, 0) as avg_seconds_to_consent,
    
    m.geographic_reach_countries

from companies c
left join metrics m on c.company_id = m.company_id
left join consent_duration d on c.company_id = d.company_id

