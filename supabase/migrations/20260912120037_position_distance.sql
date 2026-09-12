-- Distance to the door, computed where both points already are.
--
-- 20260912120036 returned only the washer's coordinates, which left the client
-- to work out how far away that is — and the client does not have the
-- customer's address as coordinates, so it would have had to be given them and
-- then reimplement a distance formula. PostGIS has both points and the formula.
--
-- Replacing the view rather than adding a second one: two views over the same
-- fact is how they drift.

drop view if exists booking_washer_position_v;

create view booking_washer_position_v
with (security_invoker = false) as
  select distinct on (l.booking_id)
         l.booking_id,
         st_y(l.location::geometry) as latitude,
         st_x(l.location::geometry) as longitude,
         l.heading,
         l.recorded_at,
         -- Metres, on the spheroid. Straight-line, deliberately: a washer
         -- three streets away is nearly there whichever way the one-way
         -- system sends them, and buying a routing API call every fifteen
         -- seconds to say so would be absurd.
         round(st_distance(l.location, a.location))::integer as distance_metres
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
  'Last known position and its distance to the door, while the job is live. Visible to that booking''s customer, its washer, and admins.';
