select * from dbo.rides
select * from dbo.stations
select * from dbo.users

select
    (select count(*) from dbo.rides) as total_rides,
    (select count(*) from dbo.stations) as total_stations,
    (select count(*) from dbo.users) as total_users,

count(case when ride_id is null then 1 else 0 end) as null_ride_ids,
count(case when user_id is null then 1 else 0 end) as null_user_ids, 
count(case when start_time is null then 1 else 0 end) as null_start_time, 
count(case when end_time is null then 1 else 0 end) as null_end_time

from dbo.rides

