# Local Postgres, shaped like Cloud SQL rather than like Supabase.
#
# Cloud SQL for PostgreSQL 17 ships PostGIS, pg_cron, pgcrypto, btree_gist and
# pg_trgm, and does not ship pg_net. This image has the same set plus pgTAP,
# which exists only so the 436 tests can run against the database production
# actually gets. See DECISIONS.md D143.
#
# Built on the official image rather than postgis/postgis, which publishes no
# arm64 build and would run under emulation on every Apple Silicon Mac. The
# official image already carries the PGDG apt repository these come from.
FROM postgres:17-bookworm

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      postgresql-17-postgis-3 \
      postgresql-17-cron \
      postgresql-17-pgtap \
      libtap-parser-sourcehandler-pgtap-perl \
 && rm -rf /var/lib/apt/lists/*
