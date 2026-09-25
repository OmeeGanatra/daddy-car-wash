-- A new address or car belongs to whoever is adding it.
--
-- Both apps add an address and a car with a plain insert that names no owner,
-- and `user_id` is NOT NULL with no default. So the row arrived with a NULL
-- owner, the ownership policy's WITH CHECK compared NULL to the caller and
-- refused it, and PostgREST answered 403. Adding a car or an address has never
-- worked for anyone: every local run signed in as a seeded customer who
-- already had both, and every test inserts them as the owner, with the id
-- spelled out. The first real customer found it on their first car.
--
-- The owner comes from the verified token rather than from the app. The
-- policy already refuses a row naming anyone else, so a client that sends
-- its own user_id still can; this only means it no longer has to.

alter table public.addresses
  alter column user_id set default app.current_user_id();

alter table public.vehicles
  alter column user_id set default app.current_user_id();

comment on column public.addresses.user_id is
  'Defaults to the caller. The ownership policy refuses any other value.';
comment on column public.vehicles.user_id is
  'Defaults to the caller. The ownership policy refuses any other value.';
