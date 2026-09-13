-- The doorstep, so the map can show both ends of the journey.
--
-- The view already joins the address to compute distance_metres; returning
-- the coordinates costs nothing extra and saves the client a second query for
-- something it is plainly entitled to — it is the customer's own address.
--
-- Still not exposed to the washer through this view: they reach the address
-- through washer_job_v, which releases it only once they are assigned (D013).

create or replace view booking_washer_position_v
with (security_invoker = false) as
  select distinct on (l.booking_id)
         l.booking_id,
         st_y(l.location::geometry) as latitude,
         st_x(l.location::geometry) as longitude,
         l.heading,
         l.recorded_at,
         round(st_distance(l.location, a.location))::integer as distance_metres,
         st_y(a.location::geometry) as destination_latitude,
         st_x(a.location::geometry) as destination_longitude
    from public.washer_locations l
    join public.bookings b on b.id = l.booking_id
    join public.addresses a on a.id = b.address_id
   where b.status in ('washer_en_route', 'washer_arrived', 'in_progress')
     and (b.customer_id = app.current_user_id()
          or b.washer_id = app.current_user_id()
          or app.is_admin())
   order by l.booking_id, l.recorded_at desc;

grant select on booking_washer_position_v to authenticated;

comment on view booking_washer_position_v is
  'Last known position, its distance to the door, and the door itself, while the job is live. Visible to that booking''s customer, its washer, and admins.';
