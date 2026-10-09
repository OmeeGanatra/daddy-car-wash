#!/usr/bin/env bash
# Make a mobile number an admin of the ops console, on the hosted database.
#
#   ./tools/make-admin.sh +919876543210 "Your Name"
#   ./tools/make-admin.sh +919876543210 "Your Name" --email you@example.com
#   ./tools/make-admin.sh +919876543210 "Your Name" --convert
#
# With --email it asks for a password (not echoed) and puts the email and
# password on the same Firebase account, so the console takes either sign-in
# (D159).
#
# Finds the Firebase sign-in for that number, creating it if nobody has signed
# in with it yet, and gives it an admin profile. Then sign in to the console
# with the number and the code Firebase texts to it (D158).
#
# One number is one profile with one role (D006): a number that already
# belongs to a customer or a washer is refused, since the person would lose
# that account — unless --convert says that is what you want. Otherwise use
# another number; a Firebase test number works too.

set -euo pipefail
cd "$(dirname "$0")/.."
export CLOUDSDK_ACTIVE_CONFIG_NAME="${CLOUDSDK_ACTIVE_CONFIG_NAME:-dcw}"
PROJECT=dcwash-4013f

fail() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

PHONE="${1:-}"
NAME="${2:-}"
EMAIL=""
CONVERT=false
shift 2 || true
while (( $# )); do
  case "$1" in
    --email) EMAIL="${2:-}"; shift 2 || true ;;
    --convert) CONVERT=true; shift ;;
    *) fail "Unknown option: $1" ;;
  esac
done
[[ "$PHONE" =~ ^\+91[6-9][0-9]{9}$ ]] || fail "usage: $0 +91XXXXXXXXXX \"Full Name\" [--email you@example.com] [--convert]"
[[ -n "$NAME" ]] || fail "Give the admin's name as the second argument."
if [[ -n "$EMAIL" ]]; then
  [[ "$EMAIL" =~ ^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$ ]] || fail "That is not an email address."
  read -r -s -p "Password for $EMAIL (8 or more characters): " PASSWORD; echo
  read -r -s -p "Again: " AGAIN; echo
  [[ "$PASSWORD" == "$AGAIN" ]] || fail "The passwords do not match."
  (( ${#PASSWORD} >= 8 )) || fail "Use at least 8 characters."
fi

TOKEN="$(gcloud auth print-access-token)"
# The body goes through stdin (printf is a builtin), so a password is never in
# any process's arguments.
api() {
  printf '%s' "$2" | curl -fsS -X POST "https://identitytoolkit.googleapis.com/v1/projects/$PROJECT/$1" \
    -H "Authorization: Bearer $TOKEN" -H "x-goog-user-project: $PROJECT" \
    -H "content-type: application/json" --data-binary @-
}

UID_="$(api accounts:lookup "{\"phoneNumber\":[\"$PHONE\"]}" |
  python3 -c 'import json,sys; u=json.load(sys.stdin).get("users") or [{}]; print(u[0].get("localId",""))')"
if [[ -z "$UID_" && -n "$EMAIL" ]]; then
  UID_="$(api accounts:lookup "{\"email\":[\"$EMAIL\"]}" |
    python3 -c 'import json,sys; u=json.load(sys.stdin).get("users") or [{}]; print(u[0].get("localId",""))')"
fi
if [[ -z "$UID_" ]]; then
  UID_="$(api accounts "{\"phoneNumber\":\"$PHONE\"}" |
    python3 -c 'import json,sys; print(json.load(sys.stdin)["localId"])')"
  echo "Created the Firebase sign-in for $PHONE."
fi
if [[ -n "$EMAIL" ]]; then
  BODY="$(UID_="$UID_" EMAIL="$EMAIL" PASSWORD="$PASSWORD" python3 -c 'import json,os; print(json.dumps({"localId": os.environ["UID_"], "email": os.environ["EMAIL"], "password": os.environ["PASSWORD"], "emailVerified": True}))')"
  api accounts:update "$BODY" >/dev/null
  unset PASSWORD AGAIN BODY
  echo "Email sign-in set for $EMAIL."
fi

# A fresh database proxy, as every tools/db.sh run starts one; nothing to apply.
DCW_DB_TARGET=cloudsql ./tools/db.sh migrate >/dev/null
PGPASSWORD="$(gcloud secrets versions access latest --secret=dcw-db-postgres-password)" \
  docker exec -i -e PGPASSWORD dcw_cloudsql_client \
  psql -h dcw_cloudsql_proxy -U postgres -d postgres -X -q -v ON_ERROR_STOP=1 \
  -v uid="$UID_" -v phone="$PHONE" -v name="$NAME" -v convert="$CONVERT" <<'SQL'
-- An aggregate always returns a row, so \gset always sets both. Any live
-- profile on the number or the sign-in that is not already an admin counts,
-- whichever Firebase account holds it.
select count(*) > 0 and not :convert as taken, coalesce(max(role::text), '') as taken_role
  from profiles
 where (phone = :'phone' or firebase_uid = :'uid')
   and deleted_at is null and role <> 'admin' \gset
\if :taken
  \echo 'That number already belongs to a' :taken_role 'account. Use another number, or --convert to make that account the admin.'
  do $$ begin raise exception 'number in use'; end $$;
\endif
insert into profiles (firebase_uid, phone, full_name, role)
values (:'uid', :'phone', :'name', 'admin')
on conflict (firebase_uid) do update
  set role = 'admin', full_name = excluded.full_name, phone = excluded.phone
returning full_name, role;
SQL
echo "Done. Sign in to the ops console with $PHONE${EMAIL:+ or $EMAIL}."
