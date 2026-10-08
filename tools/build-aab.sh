#!/usr/bin/env bash
# Build Android App Bundles for Google Play.
#
#   ./tools/build-aab.sh            # both apps
#   ./tools/build-aab.sh customer   # or washer
#
# Same identity and backend as the APKs (build-apk.sh, D153, D156), but signed
# with the Play upload key that apps/*/android/key.properties names (D162),
# and numbered by commit count like TestFlight builds, so every upload to Play
# is higher than the last. The bundles land in build/aab/.

set -euo pipefail
cd "$(dirname "$0")/.."

fail() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }
step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

case "${1:-both}" in
  customer | washer) APPS=("$1") ;;
  both) APPS=(customer washer) ;;
  *) fail "usage: $0 [customer|washer]" ;;
esac

[[ -f .env.staging ]] || fail "No .env.staging."
DEFINES=()
while IFS='=' read -r key value; do
  [[ "$key" =~ ^DCW_ ]] || continue
  DEFINES+=("--dart-define=$key=$value")
done < .env.staging

BUILD_NUMBER="$(git rev-list --count HEAD)"
OUT="$PWD/build/aab"
mkdir -p "$OUT"
for app in "${APPS[@]}"; do
  [[ -f "apps/$app/android/key.properties" ]] ||
    fail "apps/$app/android/key.properties is missing: Play refuses a bundle signed with the debug key."
  case "$app" in
    customer) name=WASHIT ;;
    washer) name=WASHIT-Partner ;;
  esac
  version="$(grep '^version:' "apps/$app/pubspec.yaml" | awk '{print $2}' | cut -d+ -f1)"
  step "Building $app $version ($BUILD_NUMBER)"
  (cd "apps/$app" && flutter build appbundle --release --flavor prod \
    -t lib/main_prod.dart --build-name="$version" --build-number="$BUILD_NUMBER" \
    "${DEFINES[@]}")
  cp "apps/$app/build/app/outputs/bundle/prodRelease/app-prod-release.aab" \
    "$OUT/$name-$version-$BUILD_NUMBER.aab"
  printf '%s\n' "$OUT/$name-$version-$BUILD_NUMBER.aab"
done
