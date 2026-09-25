#!/usr/bin/env bash
# Fires 50 simultaneous attempts to assign one washer to 50 bookings that all
# occupy the same time window, and asserts that exactly one wins.
#
# pgTAP runs in a single session and cannot produce real contention, so this
# uses 50 separate connections. See DECISIONS.md D016.

set -euo pipefail

DB_URL="${DB_URL:-postgresql://postgres:postgres@127.0.0.1:54322/postgres}"
ATTEMPTS="${ATTEMPTS:-50}"
WORKDIR="$(mktemp -d)"

# Prefer a host psql; fall back to the Supabase container so this runs on a
# developer Mac without libpq installed. Each invocation is its own connection
# either way, which is what makes the race real.
#
# The container is named, never guessed. This used to take the first container
# matching `supabase_db_*`, which on a Mac running two projects' stacks is
# whichever Docker lists first — and would seed fifty test bookings into the
# other project's database if its schema happened to fit. DB_CONTAINER=dcw_db
# races the production-shaped rig from tools/db.sh instead (D143).
DB_CONTAINER="${DB_CONTAINER:-supabase_db_Daddy}"
DB_USER="${DB_USER:-postgres}"
if command -v psql >/dev/null 2>&1 && [[ "$DB_CONTAINER" == "supabase_db_Daddy" ]]; then
  PSQL=(psql "$DB_URL")
else
  if ! docker ps --format '{{.Names}}' | grep -qx "$DB_CONTAINER"; then
    echo "Container $DB_CONTAINER is not running." >&2
    exit 1
  fi
  # Inside the container Postgres listens on 5432, not the host-mapped port.
  PSQL=(docker exec -i "$DB_CONTAINER" psql "postgresql://$DB_USER@127.0.0.1:5432/postgres")
fi

psql_q() { "${PSQL[@]}" -v ON_ERROR_STOP=1 -qtA "$@"; }

# Everything the race creates, removed again whether it passes, fails or is
# interrupted. It used to delete only the bookings, which left a "Race Zone"
# over Bandra in whatever database it ran against — and from then on
# 06_views_test found that zone instead of its own, and a point in Bandra
# resolved to a zone nobody had drawn.
cleanup() {
  psql_q >/dev/null <<'SQL' || true
begin;
delete from bookings           where booking_code like 'DCW-RACE%';
delete from vehicles           where id = '9f000000-0000-0000-0000-0000000000ff';
delete from addresses          where id = '9a000000-0000-0000-0000-0000000000ff';
delete from washer_profiles    where user_id = '9e000000-0000-0000-0000-0000000000ff';
delete from profiles           where id in ('9c000000-0000-0000-0000-0000000000ff',
                                            '9e000000-0000-0000-0000-0000000000ff');
delete from services           where id = '9b100000-0000-0000-0000-0000000000ff';
delete from service_categories where id = '9b000000-0000-0000-0000-0000000000ff';
delete from zones              where id = '9d000000-0000-0000-0000-0000000000ff';
commit;
SQL
  rm -rf "$WORKDIR"
}
trap cleanup EXIT

echo "Seeding ${ATTEMPTS} competing bookings..."
psql_q <<SQL
begin;
delete from bookings      where booking_code like 'DCW-RACE%';
delete from washer_profiles where user_id = '9e000000-0000-0000-0000-0000000000ff';
delete from profiles      where firebase_uid in ('fb_race_customer_0000000','fb_race_washer_00000000');

insert into profiles (id, firebase_uid, phone, full_name, role) values
  ('9c000000-0000-0000-0000-0000000000ff','fb_race_customer_0000000','+919876599001','Race Customer','customer'),
  ('9e000000-0000-0000-0000-0000000000ff','fb_race_washer_00000000','+919876599002','Race Washer','washer');
insert into washer_profiles (user_id, status) values
  ('9e000000-0000-0000-0000-0000000000ff','active');

insert into zones (id, name, boundary) values
  ('9d000000-0000-0000-0000-0000000000ff','Race Zone',
   st_geomfromtext('MULTIPOLYGON(((72.8 19.0,72.9 19.0,72.9 19.1,72.8 19.1,72.8 19.0)))',4326)::geography)
on conflict do nothing;
insert into addresses (id,user_id,line1,city,state,pincode,location) values
  ('9a000000-0000-0000-0000-0000000000ff','9c000000-0000-0000-0000-0000000000ff',
   '1 Race Road','Mumbai','Maharashtra','400050', st_point(72.85,19.05)::geography)
on conflict do nothing;
insert into vehicles (id,user_id,make,model,registration_no,vehicle_class) values
  ('9f000000-0000-0000-0000-0000000000ff','9c000000-0000-0000-0000-0000000000ff',
   'Honda','City','MH99XX9999','sedan')
on conflict do nothing;
insert into service_categories (id,name,slug) values
  ('9b000000-0000-0000-0000-0000000000ff','Race','race-cat') on conflict do nothing;
insert into services (id,category_id,name,slug,duration_minutes) values
  ('9b100000-0000-0000-0000-0000000000ff','9b000000-0000-0000-0000-0000000000ff',
   'Race Wash','race-wash',45) on conflict do nothing;

insert into bookings (
  booking_code, customer_id, vehicle_id, address_id, zone_id, service_id,
  scheduled_start, scheduled_end, status
)
select
  'DCW-RACE' || lpad(g::text, 3, '0'),
  '9c000000-0000-0000-0000-0000000000ff',
  '9f000000-0000-0000-0000-0000000000ff',
  '9a000000-0000-0000-0000-0000000000ff',
  '9d000000-0000-0000-0000-0000000000ff',
  '9b100000-0000-0000-0000-0000000000ff',
  '2026-11-01 09:00+05:30', '2026-11-01 10:00+05:30', 'confirmed'
from generate_series(1, ${ATTEMPTS}) g;
commit;
SQL

# Portable across bash 3.2, which macOS still ships and which has no mapfile.
IDS=()
while IFS= read -r line; do
  [[ -n "$line" ]] && IDS+=("$line")
done < <(psql_q -c \
  "select id from bookings where booking_code like 'DCW-RACE%' order by booking_code")

echo "Firing ${#IDS[@]} simultaneous assignments at one washer..."
for id in "${IDS[@]}"; do
  (
    if "${PSQL[@]}" -v ON_ERROR_STOP=1 -qtA -c \
      "update bookings
          set status = 'assigned',
              washer_id = '9e000000-0000-0000-0000-0000000000ff'
        where id = '${id}'" >/dev/null 2>&1
    then echo won > "$WORKDIR/${id}"
    else echo lost > "$WORKDIR/${id}"
    fi
  ) &
done
wait

WINNERS=$(grep -l won "$WORKDIR"/* 2>/dev/null | wc -l | tr -d ' ')
ASSIGNED=$(psql_q -c \
  "select count(*) from bookings
    where booking_code like 'DCW-RACE%' and status = 'assigned'")

echo
echo "  claimed success : ${WINNERS}"
echo "  actually assigned: ${ASSIGNED}"

if [[ "$WINNERS" == "1" && "$ASSIGNED" == "1" ]]; then
  echo "PASS — exactly one assignment won out of ${ATTEMPTS}."
  exit 0
fi
echo "FAIL — expected exactly 1 winner, got ${WINNERS} claimed / ${ASSIGNED} assigned."
exit 1
