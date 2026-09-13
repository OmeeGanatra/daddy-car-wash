-- What the customer may know about their washer.
--
-- `profiles` is self-only under RLS, which is right — but it means a customer
-- joining to their washer's row gets nothing back, so "Ravi is on the way"
-- renders as "null is on the way". Found by querying as a seeded customer;
-- no test caught it, because the fake repositories do not model RLS.
--
-- The answer is the same shape as washer_job_v (D013): a view that projects
-- exactly what the other party is entitled to, because "show the name but not
-- the number" is a column rule and RLS filters rows.

create view booking_washer_v
with (security_invoker = false) as
  select b.id as booking_id,
         -- First name only. The full name is more than the customer needs to
         -- recognise someone at their gate, and the surname is somebody's.
         split_part(p.full_name, ' ', 1) as washer_first_name,
         w.rating_avg   as washer_rating,
         w.jobs_completed as washer_jobs_completed,
         w.vehicle_type as washer_vehicle_type
    from public.bookings b
    join public.profiles p on p.id = b.washer_id
    join public.washer_profiles w on w.user_id = b.washer_id
   where b.washer_id is not null
     and (b.customer_id = app.current_user_id() or app.is_admin());

grant select on booking_washer_v to authenticated;

comment on view booking_washer_v is
  'The customer''s view of their washer: a first name and a rating, never a phone number. Deliberately not symmetric with washer_job_v, which gives the washer no customer name at all — the customer is the one who has to recognise a stranger at their gate.';
