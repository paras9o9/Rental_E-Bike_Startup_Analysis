--- Checking Data Quality and Statistics Summary
select
    min(distance_km) as min_dist,
    max(distance_km) as max_dist,
    avg(distance_km) as avg_dist,
    min(datediff(minute, start_time, end_time)) as min_duration_mins,
    max(datediff(minute, start_time, end_time)) as max_duration_mins,
    avg(datediff(minute, start_time, end_time)) as avg_duration_mins

from dbo.rides;

--- Identiying Data Quality Issues and Short Trips
select
    sum(case when datediff(minute, start_time, end_time) < 2 then 1 else 0 end) as short_duration_trips,
    sum(case when distance_km = 0 then 1 else 0 end) as zero_distance

from dbo.rides;

--- Analysing User Membership and Ride Patterns
select
    u.membership_level,
    count(r.ride_id) as total_rides,
    avg(r.distance_km) as avg_distance_km,
    avg(DATEDIFF(MINUTE, r.start_time, r.end_time)) as avg_duration_mins

from dbo.rides as r
join dbo.users as u on r.user_id = u.user_id

group by u.membership_level
order by total_rides desc;

--- Identifying Peak Hours
select
    datepart(hour, start_time) as hour_of_day,
    count(*) as ride_count

from dbo.rides

group by datepart(hour, start_time)
order by hour_of_day;

--- Popular Stations Analysis
select top 10
    s.station_name,
    count(r.ride_id) as total_starts

from dbo.rides as r
join dbo.stations as s on r.start_station_id = s.station_id

group by s.station_name
order by total_starts desc;

--- Categorising Ride Length
select
    case
        when DATEDIFF(MINUTE, start_time, end_time) <= 10 then 'Short (<10m)'
        when DATEDIFF(minute, start_time, end_time) between 11 and 30 then 'medium (11-30m)'
        else 'Long (>30m)'
    end as ride_category,
    count(*) AS count_of_rides

from dbo.rides

group by
    case
        when DATEDIFF(MINUTE, start_time, end_time) <= 10 then 'Short (<10m)'
        when DATEDIFF(minute, start_time, end_time) between 11 and 30 then 'medium (11-30m)'
        else 'Long (>30m)'
    end
order by count_of_rides DESC;

--- Calculating Net Flow of E-bikes at Stations
with departure as (
    select start_station_id, count(*) as total_departures
    from dbo.rides
    where start_station_id is not null
    group by start_station_id
),

arrivals as (
    select end_station_id, count(*) as total_arrivals
    from dbo.rides
    where end_station_id is not null
    group by end_station_id
)

select
    s.station_id,
    s.station_name,
    coalesce(d.total_departures, 0) as total_departures,
    coalesce(a.total_arrivals, 0) as total_arrivals,
    coalesce(a.total_arrivals, 0) - COALESCE(d.total_departures, 0) as net_flow  

from dbo.stations as s 
left join departure as d on s.station_id = d.start_station_id
left join arrivals as a on s.station_id = a.end_station_id

order by net_flow asc;

--- User Retention and Monthly Signups Analysis
with monthly_signups as (
    select
        datetrunc(month, created_at) as signup_month,
        count(user_id) as new_user_count
    from dbo.users
    where created_at is not null
    group by datetrunc(month, created_at)
),
with_prev as (
select
    signup_month,
    new_user_count,
    lag(new_user_count) over (order by signup_month) as previous_month_count,
    lag(signup_month) over (order by signup_month) as previous_signup_month
from monthly_signups
)
select
    signup_month,
    new_user_count,
    previous_month_count,
    case
        when previous_month_count is null or previous_month_count = 0 then null
        when datediff(month, previous_signup_month, signup_month) > 1 then null
        else round(
            (cast(new_user_count as decimal(18, 4))) - cast(previous_month_count as decimal(18, 4))
            / cast(previous_month_count as decimal(18, 4)) * 100.0,
            2
        )
    end as monthly_growth_pct
from with_prev
order by signup_month;

