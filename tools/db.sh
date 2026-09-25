#!/usr/bin/env bash
# The local database, on the same Postgres shape production runs on Google.
#
#   ./tools/db.sh reset     rebuild from nothing: bootstrap, migrate, seed
#   ./tools/db.sh migrate   apply any migration not yet applied
#   ./tools/db.sh test      run the pgTAP suite
#   ./tools/db.sh psql      a shell, as the owner
#
# Applies the files in supabase/migrations byte for byte, with one exception
# that is written down below. See DECISIONS.md D143.

set -euo pipefail
cd "$(dirname "$0")/.."

COMPOSE=(docker compose -f infra/docker-compose.yml)
DB=dcw_db
OWNER="${DCW_DB_OWNER:-dcw_owner}"

# Whether the owner gets BYPASSRLS. Supabase's `postgres` has it; whether
# Cloud SQL's does is the open question in D143, so the rig can run both ways.
BYPASSRLS="${DCW_DB_BYPASSRLS:-true}"

step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }
fail() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

as_super() { docker exec -i "$DB" psql -X -q -v ON_ERROR_STOP=1 -U postgres -d postgres "$@"; }
as_owner() { docker exec -i "$DB" psql -X -q -v ON_ERROR_STOP=1 -U "$OWNER" -d postgres "$@"; }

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
  if [[ "$BYPASSRLS" == "true" ]]; then
    as_super -c "alter role \"$OWNER\" bypassrls"
  else
    as_super -c "alter role \"$OWNER\" nobypassrls"
  fi
  printf 'owner %s, bypassrls=%s\n' "$OWNER" "$BYPASSRLS"
}

migrate() {
  step "Applying migrations"
  as_owner <<'SQL'
create schema if not exists dcw_meta;
create table if not exists dcw_meta.schema_migrations (
  version    text primary key,
  applied_at timestamptz not null default now()
);
SQL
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
  for file in supabase/seeds/*.sql; do
    as_owner < "$file" >/dev/null || fail "Seed failed: $(basename "$file")"
  done
  echo "done"
}

run_tests() {
  step "pgTAP"
  docker exec "$DB" pg_prove -U "$OWNER" -d postgres --ext .sql -r /dcw/tests
}

case "${1:-}" in
  reset)
    "${COMPOSE[@]}" down -v --remove-orphans >/dev/null 2>&1 || true
    up; bootstrap; migrate; seed
    ;;
  migrate) migrate ;;
  test)    run_tests ;;
  psql)    docker exec -it "$DB" psql -U "$OWNER" -d postgres ;;
  *)
    echo "usage: $0 reset|migrate|test|psql" >&2
    exit 64
    ;;
esac
