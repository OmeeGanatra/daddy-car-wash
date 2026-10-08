#!/usr/bin/env bash
# Build Android APKs of the apps against the hosted API, to hand to people.
#
#   ./tools/build-apk.sh            # both apps
#   ./tools/build-apk.sh customer   # or washer
#
# The production identity — com.daddycarwash.customer, "WASHIT" — is
# the one registered in Firebase, so that is the Android flavor; the backend
# comes from .env.staging through the production entry point, which hides
# the STAGING ribbon, as the App Store build does (D156).
# Signed with this Mac's debug key, whose fingerprints are registered in
# Firebase for phone sign-in: fine for installing by hand, not for the Play
# Store (DECISIONS.md D034). The APKs land in build/apk/.

set -euo pipefail
cd "$(dirname "$0")/.."

fail() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }
step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

case "${1:-both}" in
  customer | washer) APPS=("$1") ;;
  both) APPS=(customer washer) ;;
  *) fail "usage: $0 [customer|washer]" ;;
esac

[[ -f .env.staging ]] || fail "No .env.staging. Copy .env.staging.example and fill it in."
DEFINES=()
while IFS='=' read -r key value; do
  [[ "$key" =~ ^DCW_ ]] || continue
  DEFINES+=("--dart-define=$key=$value")
done < .env.staging
for required in DCW_SUPABASE_URL DCW_FIREBASE_ANDROID_API_KEY; do
  grep -q "^$required=." .env.staging || fail "$required is empty in .env.staging."
done

API="$(grep '^DCW_SUPABASE_URL=' .env.staging | cut -d= -f2-)"
curl -fsS -o /dev/null --max-time 20 "$API/health" ||
  fail "The API is not answering at $API. Deploy it with tools/deploy-api.sh."

OUT="$PWD/build/apk"
mkdir -p "$OUT"
for app in "${APPS[@]}"; do
  case "$app" in
    customer) name=WASHIT ;;
    washer) name=WASHIT-Partner ;;
  esac
  step "Building $app"
  (cd "apps/$app" && flutter build apk --release --flavor prod \
    -t lib/main_prod.dart "${DEFINES[@]}")
  version="$(grep '^version:' "apps/$app/pubspec.yaml" | awk '{print $2}' | tr '+' '-')"
  cp "apps/$app/build/app/outputs/flutter-apk/app-prod-release.apk" "$OUT/$name-$version.apk"
  printf '%s\n' "$OUT/$name-$version.apk"
done
