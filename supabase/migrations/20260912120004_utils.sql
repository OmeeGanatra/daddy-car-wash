-- Shared helpers that depend on no application table.

-- ---------------------------------------------------------------------------
-- Timestamps
-- ---------------------------------------------------------------------------

create or replace function app.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- Attaches the updated_at trigger to a table. Saves repeating the same eight
-- lines on thirty tables, and guarantees they are identical.
create or replace function app.attach_updated_at(target regclass)
returns void
language plpgsql
as $$
begin
  execute format(
    'create trigger set_updated_at before update on %s
       for each row execute function app.set_updated_at()',
    target
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Booking codes
-- ---------------------------------------------------------------------------

-- Human-readable booking reference, e.g. DCW-A4F92K.
--
-- Uses an unambiguous alphabet: no O/0, no I/1/L. Customers read these aloud
-- to washers over the phone, and support staff type them from handwriting.
create or replace function app.generate_booking_code()
returns text
language plpgsql
volatile
as $$
declare
  alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  result text := '';
  i integer;
begin
  for i in 1..6 loop
    result := result || substr(
      alphabet,
      1 + floor(random() * length(alphabet))::int,
      1
    );
  end loop;
  return 'DCW-' || result;
end;
$$;

comment on function app.generate_booking_code() is
  'Unambiguous alphabet (no O/0/I/1/L) because these codes are read aloud and handwritten.';
