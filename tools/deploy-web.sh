#!/usr/bin/env bash
# Build and publish www.washit.me: the site's pages, and the customer app's
# web build at /book (D161).
#
#   ./tools/deploy-web.sh
#
# The web build signs in with Firebase phone auth from the browser, which
# Firebase allows only on authorized domains: www.washit.me (and washit.me)
# must be listed in Firebase → DCWash → Authentication → Settings →
# Authorized domains.

set -euo pipefail
cd "$(dirname "$0")/.."

[[ -f .env.staging ]] || { echo "No .env.staging." >&2; exit 1; }
grep -q '^DCW_FIREBASE_WEB_API_KEY=.' .env.staging ||
  { echo "DCW_FIREBASE_WEB_API_KEY is empty in .env.staging." >&2; exit 1; }
DEFINES=()
while IFS='=' read -r key value; do
  [[ "$key" =~ ^DCW_ ]] || continue
  DEFINES+=("--dart-define=$key=$value")
done < .env.staging

(cd apps/customer && flutter build web --release -t lib/main_prod.dart \
  --base-href /book/ "${DEFINES[@]}")
rm -rf web/landing/public/book
cp -R apps/customer/build/web web/landing/public/book

web/landing/build.sh
(cd web/landing && firebase --account ganatraomee@gmail.com deploy --only hosting \
  --project daddy-car-wash-dev --non-interactive)
printf '\nLive: https://www.washit.me and https://www.washit.me/book/\n'
