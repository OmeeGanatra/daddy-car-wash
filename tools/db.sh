#!/usr/bin/env bash
# The database, on the same Postgres shape production runs on Google.
#
#   ./tools/db.sh reset      rebuild the local rig from nothing: bootstrap, migrate, seed
#   ./tools/db.sh migrate    apply any migration not yet applied
#   ./tools/db.sh seed       apply any seed not yet applied
#   ./tools/db.sh test       run the pgTAP suite
#   ./tools/db.sh psql       a shell, as the owner
#
# With DCW_DB_TARGET=cloudsql the same commands, except reset, act on the
# Cloud SQL instance in DCWash instead, through Google's Auth Proxy. One more
# command exists there:
#
#   ./tools/db.sh bootstrap  once per new instance, before its first migrate
#
# Applies the files in supabase/migrations byte for byte, with one exception
# that is written down below. See DECISIONS.md D143.

set -euo pipefail
cd "$(dirname "$0")/.."

COMPOSE=(docker compose -f infra/docker-compose.yml)
TARGET="${DCW_DB_TARGET:-local}"

step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }
fail() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

case "$TARGET" in
  local)
    CLIENT=dcw_db
    OWNER="${DCW_DB_OWNER:-dcw_owner}"
    PSQL_AS_SUPER=(psql -X -q -v ON_ERROR_STOP=1 -U postgres -d postgres)
    PSQL_AS_OWNER=(psql -X -q -v ON_ERROR_STOP=1 -U "$OWNER" -d postgres)
    PROVE=(pg_prove -U "$OWNER" -d postgres)
    SHELL_CMD=(psql -U "$OWNER" -d postgres)
    # Every seed, fake people and bookings included, so every screen has
    # something on it.
    SEEDS=(supabase/seeds/*.sql)
    ;;
  cloudsql)
    INSTANCE="${DCW_CLOUDSQL_INSTANCE:-dcwash-4013f:asia-south1:dcw-db}"
    NETWORK=dcw_cloudsql
    PROXY=dcw_cloudsql_proxy
    CLIENT=dcw_cloudsql_client
    # Cloud SQL has no superuser to hand out. `postgres` is the most
    # privileged role there is, and it owns the schema, so it is both.
    OWNER=postgres
    PSQL_AS_SUPER=(psql -X -q -v ON_ERROR_STOP=1 -h "$PROXY" -U postgres -d postgres)
    PSQL_AS_OWNER=("${PSQL_AS_SUPER[@]}")
    PROVE=(pg_prove -h "$PROXY" -U postgres -d postgres)
    SHELL_CMD=(psql -h "$PROXY" -U postgres -d postgres)
    # Reference data only: the catalogue, notification copy and the service
    # area. The seeded customers and washers have made-up
    # Firebase UIDs no real phone can ever sign in as, so on a hosted database
    # they would be nothing but clutter in the ops console.
    SEEDS=(
      supabase/seeds/01_catalog.sql
      supabase/seeds/04_notifications.sql
      supabase/seeds/05_notifications_hi.sql
      supabase/seeds/06_catalog_hi.sql
      supabase/seeds/07_mumbai_service_area.sql
    )
    export CLOUDSDK_ACTIVE_CONFIG_NAME="${CLOUDSDK_ACTIVE_CONFIG_NAME:-dcw}"
    ;;
  *)
    fail "DCW_DB_TARGET must be local or cloudsql, not '$TARGET'."
    ;;
esac

as_super() { docker exec -i -e PGPASSWORD "$CLIENT" "${PSQL_AS_SUPER[@]}" "$@"; }
as_owner() { docker exec -i -e PGPASSWORD "$CLIENT" "${PSQL_AS_OWNER[@]}" "$@"; }

# Reaches the instance the way Cloud Run does: through the Cloud SQL connector,
# with no authorised networks opened and no password travelling in the clear.
#
# The proxy authenticates with a one-hour token from the gcloud login rather
# than a service-account key, so no key file exists on this Mac to leak. The
# client container is the rig's own image — psql and pg_prove at the same major
# version as the server — started as a client, not a database.
connect_cloudsql() {
  step "Connecting to $INSTANCE"
  docker network inspect "$NETWORK" >/dev/null 2>&1 \
    || docker network create "$NETWORK" >/dev/null

  # A fresh proxy every run, since its token lasts an hour. It runs with --rm,
  # so stopping the last one is what frees the name for the next.
  if docker inspect "$PROXY" >/dev/null 2>&1; then
    docker stop "$PROXY" >/dev/null 2>&1 || true
    for _ in $(seq 1 50); do
      docker inspect "$PROXY" >/dev/null 2>&1 || break
      sleep 0.2
    done
  fi
  CSQL_PROXY_TOKEN="$(gcloud auth print-access-token)" docker run -d --rm \
    --name "$PROXY" --network "$NETWORK" -e CSQL_PROXY_TOKEN \
    gcr.io/cloud-sql-connectors/cloud-sql-proxy:2.18.2 \
    --address 0.0.0.0 --port 5432 "$INSTANCE" >/dev/null

  # Started again if Docker was restarted under it; made if it never existed.
  if docker inspect "$CLIENT" >/dev/null 2>&1; then
    docker start "$CLIENT" >/dev/null
  else
    "${COMPOSE[@]}" build db >/dev/null
    docker run -d --name "$CLIENT" --network "$NETWORK" \
      -v "$PWD/supabase/tests:/dcw/tests:ro" \
      --entrypoint sleep dcw-postgres:17 infinity >/dev/null
  fi

  # Read from Secret Manager into this process's environment and handed to
  # psql the same way. Never an argument, never echoed.
  PGPASSWORD="$(gcloud secrets versions access latest --secret=dcw-db-postgres-password)"
  export PGPASSWORD

  for _ in $(seq 1 30); do
    if docker exec "$CLIENT" pg_isready -q -h "$PROXY" -p 5432; then
      return 0
    fi
    sleep 1
  done
  fail "The Cloud SQL proxy never answered. See: docker logs $PROXY"
}

# The one place a migration file is not applied verbatim.
#
# 20260912120001 creates pg_net, which Cloud SQL does not ship. Its single use
# is a once-a-minute knock on the push sender that Cloud Scheduler does on
# Google, and the function that calls it already returns early when no sender
# URL is configured. Deleting only that line, and failing on any other error,
# keeps the adaptation small enough to read.
adapt() {
  sed -E '/^[[:space:]]*create extension if not exists pg_net([[:space:]]|;)/d'
}

up() {
  step "Starting Postgres"
  "${COMPOSE[@]}" up -d --build --wait db
}

bootstrap() {
  step "Bootstrapping what Supabase used to provide"
  as_super -v owner="$OWNER" < infra/postgres/bootstrap.sql
  if [[ "$TARGET" == "cloudsql" ]]; then
    authenticator_password
  fi
  printf 'owner %s\n' "$OWNER"
}

# PostgREST logs in as `authenticator`. The rig trusts every local connection,
# so there it needs no password; on Cloud SQL it gets one, generated here once
# and kept only in Secret Manager, where Cloud Run reads it.
authenticator_password() {
  local secret=dcw-db-authenticator-password
  if ! gcloud secrets describe "$secret" >/dev/null 2>&1; then
    openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | cut -c1-40 \
      | gcloud secrets create "$secret" --replication-policy=automatic --data-file=- >/dev/null
  fi
  # Over stdin, so it is never a process argument. Alphanumeric by
  # construction, so it needs no quoting beyond the literal's own.
  { printf "alter role authenticator password '"
    gcloud secrets versions access latest --secret="$secret"
    printf "';\n"
  } | as_super >/dev/null
  echo "authenticator can log in; its password is in Secret Manager as $secret"
}

# Where applied migrations and seeds are recorded, so either command can be
# run again and does only what is new.
meta() {
  as_owner <<'SQL'
create schema if not exists dcw_meta;
create table if not exists dcw_meta.schema_migrations (
  version    text primary key,
  applied_at timestamptz not null default now()
);
create table if not exists dcw_meta.seeds (
  name       text primary key,
  applied_at timestamptz not null default now()
);
SQL
}

migrate() {
  step "Applying migrations"
  meta
  local applied=0
  for file in supabase/migrations/*.sql; do
    local version
    version="$(basename "$file" .sql)"
    if [[ -n "$(as_owner -tA -c "select 1 from dcw_meta.schema_migrations where version = '$version'")" ]]; then
      continue
    fi
    # One transaction per file, like Supabase: a migration either lands whole
    # or not at all.
    if ! adapt < "$file" | as_owner -1 >/dev/null; then
      fail "Failed at $version."
    fi
    as_owner -c "insert into dcw_meta.schema_migrations (version) values ('$version')"
    applied=$((applied + 1))
  done
  printf '%d applied\n' "$applied"
}

seed() {
  step "Seeding"
  meta
  local applied=0
  for file in "${SEEDS[@]}"; do
    local name
    name="$(basename "$file" .sql)"
    if [[ -n "$(as_owner -tA -c "select 1 from dcw_meta.seeds where name = '$name'")" ]]; then
      continue
    fi
    # The seed and the note that it ran commit together. None of them is
    # written to be run twice.
    if ! { cat "$file"; printf "\ninsert into dcw_meta.seeds (name) values ('%s');\n" "$name"; } \
      | as_owner -1 >/dev/null; then
      fail "Seed failed: $name"
    fi
    applied=$((applied + 1))
  done
  printf '%d applied\n' "$applied"
}

run_tests() {
  step "pgTAP"
  docker exec -e PGPASSWORD "$CLIENT" "${PROVE[@]}" --ext .sql -r /dcw/tests
}

if [[ "$TARGET" == "cloudsql" ]]; then
  case "${1:-}" in
    reset) fail "reset drops the database. It only exists for the local rig." ;;
    bootstrap | migrate | seed | test | psql) connect_cloudsql ;;
  esac
fi

case "${1:-}" in
  reset)
    "${COMPOSE[@]}" down -v --remove-orphans >/dev/null 2>&1 || true
    up; bootstrap; migrate; seed
    ;;
  bootstrap) [[ "$TARGET" == "cloudsql" ]] || fail "Locally, bootstrap is part of reset."; bootstrap ;;
  migrate) migrate ;;
  seed)    seed ;;
  test)    run_tests ;;
  psql)    docker exec -it -e PGPASSWORD "$CLIENT" "${SHELL_CMD[@]}" ;;
  *)
    echo "usage: $0 reset|bootstrap|migrate|seed|test|psql" >&2
    exit 64
    ;;
esac
