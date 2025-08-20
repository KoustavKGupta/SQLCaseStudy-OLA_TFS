create database Ola_cabs_db;
use Ola_cabs_db;
describe data;
set sql_safe_updates = 0;
update data
set pickup_date = str_to_date(pickup_date, "%d-%m-%Y");
Alter table data 
modify pickup_date date;
Alter table data 
modify pickup_time time;
update data
set pickup_datetime = str_to_date(pickup_datetime, "%d-%m-%Y %H:%i");
Alter table data 
modify pickup_datetime datetime;
update data
set Confirmed_at = str_to_date(Confirmed_at, "%d-%m-%Y %H:%i");
Alter table data 
modify Confirmed_at datetime;
select weekday(pickup_date)
from data;
Alter table data
add column weekday text after pickup_datetime;
update data
set weekday = weekday(pickup_datetime);
/*1 Find hour of 'pickup' and 'confirmed_at' time, and make a column of 
weekday as "Sun,Mon, etc"next to pickup_datetime*/
update data 
set weekday = 
case when weekday=0 then "Monday"
when weekday=1 then "Tuesday"
when weekday=2 then "Wednesday"
when weekday=3 then "Thursday"
when weekday=4 then "Friday"
when weekday=5 then "Saturday"
when weekday=6 then "Sunday"
else null
end;

/*2 Make a table with count of bookings 
with booking_type = p2p catgorized by booking mode as 'phone', 'online','app',etc */

select booking_mode, count(*) as cnt
from data
where booking_type = "p2p"
group by booking_mode;

/*3 Create columns for pickup and drop ZONES 
(using Localities data containing Zone IDs against each area) and
--         fill corresponding values against pick-area and drop_area, using Sheet'Localities' */

create view pickup_zone as 
select b.zone_id, a.pickuparea 
from data as a
left join localities as b
on a.pickuparea = b.area;

create view drop_zone as 
select b.zone_id, a.droparea
from data as a
inner join localities as b
on a.droparea = b.area;

/*4. Find top 5 drop zones in terms of  average revenue */

select b.zone_id, round(avg(a.fare),0) as avg_fare
from data as a
inner join drop_zone as b
on a.droparea=b.droparea
group by 1
order by avg_fare desc
limit 5;

/* 5. Find all unique driver numbers grouped by top 5 pickzones */
create view top5pickupzone as
select distinct b.zone_id, ceil(sum(a.fare)) as revenue
from data as a
inner join pickup_zone as b
on a.pickuparea = b.pickuparea
group by 1
order by revenue desc
limit 5;
with cte as (select distinct b.zone_id, a.pickuparea, a.driver_number, ceil(sum(a.fare)) as revenue
from data as a 
inner join pickup_zone as b
on a.pickuparea = b.pickuparea
where a.driver_number is not null
group by 1,2,3
order by 1,2,3,4 desc)
select *
from cte
where zone_id in (select zone_id from top5pickupzone)
order by zone_id, driver_number, revenue;

/* Make a list of top 10 driver by driver numbers 
in terms of fare collected where service_status is done, done-issue */

select driver_number, ceil(sum(fare)) as revenue
from data
where service_status = "done"
group by driver_number
order by revenue desc
limit 10;

/*Q7 - Make a hourwise table of bookings for week between Nov01-Nov-07
and highlight the hours with more than average no.of bookings day wise*/


with cte as (
select day(pickup_date) as dt, hour(pickup_time) as hours, count(booking_id) as bookings
from data
where pickup_date between "2013-11-01" and "2013-11-07"
group by dt, hours 
order by dt, hours asc), cte2 as (select dt, round(avg(bookings),0) as day_wise_avg_bookings
from cte
group by dt
order by dt)
select a.dt, a.hours, a.bookings, b.day_wise_avg_bookings, if(bookings>day_wise_avg_bookings,"more than avg",
"less than avg") as highlights
from cte as a left join cte2 as b
on a.dt = b.dt
order by a.dt, a.hours;


