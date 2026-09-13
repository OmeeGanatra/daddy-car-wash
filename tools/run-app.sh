#!/usr/bin/env bash
# Runs an app against the local stack with the dart-defines it needs.
#
# Reads .env.local, which is gitignored. No --flavor: the entry point already
# chooses it (main_dev.dart passes DcwFlavor.dev), and iOS has no matching
# Xcode scheme — see DECISIONS.md D034.
set -euo pipefail
cd "$(dirname "$0")/.."

APP="${1:-customer}"
shift || true

if [[ ! -f .env.local ]]; then
  echo "No .env.local. Copy the keys from \`supabase status\` into one." >&2
  exit 1
fi

DEFINES=()
while IFS='=' read -r key value; do
  [[ "$key" =~ ^[A-Z] ]] || continue
  DEFINES+=("--dart-define=$key=$value")
done < .env.local

cd "apps/$APP"
exec flutter run -t lib/main_dev.dart "${DEFINES[@]}" "$@"
