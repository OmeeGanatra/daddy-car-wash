#!/usr/bin/env bash
# Build, sign and upload one app to TestFlight.
#
#   ./tools/testflight.sh customer            build and upload with an API key
#   ./tools/testflight.sh washer --xcode      build, then upload from Xcode
#
# --xcode stops once the archive is built and opens it in Xcode's Organizer,
# where Distribute App uploads it under the Apple ID Xcode is signed in with.
# No API key needed, and Xcode makes the distribution certificate itself the
# first time. Everything that decides what the build is — the production entry
# point, .env.staging, the build number — is the same either way.
#
# Reads .env.staging for the dart-defines the app needs — a TestFlight build
# runs on a phone that is not this Mac, so DCW_SUPABASE_URL has to be the API
# on Cloud Run rather than 127.0.0.1. That file is gitignored beside
# .env.local.
#
# Uploads with an App Store Connect API key (.p8) rather than an Apple ID and
# password: a key is scoped, revocable, and does not need the interactive
# two-factor prompt that makes an Apple ID useless in a script. Put the three
# values in .env.staging too. See DECISIONS.md D142.

set -euo pipefail
cd "$(dirname "$0")/.."

APP="${1:-}"
MODE="${2:-}"
if [[ "$APP" != "customer" && "$APP" != "washer" ]] ||
  [[ -n "$MODE" && "$MODE" != "--xcode" ]]; then
  echo "usage: $0 customer|washer [--xcode]" >&2
  exit 64
fi

fail() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }
step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

# ---- what the build needs ---------------------------------------------------

[[ -f .env.staging ]] || fail "No .env.staging. See the TestFlight section of README.md."

DEFINES=()
while IFS='=' read -r key value; do
  [[ "$key" =~ ^DCW_ ]] || continue
  DEFINES+=("--dart-define=$key=$value")
done < .env.staging

# shellcheck disable=SC1091
set -a; source .env.staging; set +a

for required in DCW_SUPABASE_URL DCW_SUPABASE_PUBLISHABLE_KEY DCW_FIREBASE_PROJECT_ID DCW_FIREBASE_IOS_API_KEY DCW_FIREBASE_ANDROID_API_KEY; do
  [[ -n "${!required:-}" ]] || fail "$required is not set in .env.staging."
done

# The one mistake that produces a build which installs, opens, and then does
# nothing: a hosted-looking config still pointing at this machine.
case "$DCW_SUPABASE_URL" in
  *127.0.0.1*|*localhost*)
    fail "DCW_SUPABASE_URL points at this Mac. A phone cannot reach it — use the API on Cloud Run (tools/deploy-api.sh prints its URL)."
    ;;
esac

# ---- version ----------------------------------------------------------------
#
# The build number has to climb on every upload or App Store Connect rejects
# the binary. Commit count is monotonic, needs nothing stored, and ties a
# TestFlight build back to a commit.

BUILD_NUMBER="$(git rev-list --count HEAD)"
VERSION="$(grep '^version:' "apps/$APP/pubspec.yaml" | sed 's/version: *//; s/+.*//')"
step "$APP $VERSION ($BUILD_NUMBER) — $(git rev-parse --short HEAD)"

if [[ -n "$(git status --porcelain)" ]]; then
  printf '\033[33mWorking tree is dirty. This build will not match any commit.\033[0m\n'
fi

# ---- build ------------------------------------------------------------------

step "Building"
BUILT=0
(
  cd "apps/$APP"
  # The production entry point: the same hosted API as staging (.env.staging
  # is the only hosted environment), without the STAGING ribbon that App
  # Review and every customer would otherwise see (D156).
  flutter build ipa \
    -t lib/main_prod.dart \
    --release \
    --build-name="$VERSION" \
    --build-number="$BUILD_NUMBER" \
    "${DEFINES[@]}" \
    --export-options-plist=ios/ExportOptions.plist
) || BUILT=$?

ARCHIVE="apps/$APP/build/ios/archive/Runner.xcarchive"
if [[ "$MODE" == "--xcode" ]]; then
  # The export after the archive needs a distribution certificate, which
  # Xcode creates during Distribute App if there is none yet. So a failed
  # export is expected here; a missing archive is not.
  [[ -d "$ARCHIVE" ]] || fail "No archive was produced. The build output above says why."
  step "Opening $APP $VERSION ($BUILD_NUMBER) in Xcode's Organizer"
  open "$ARCHIVE"
  printf 'Distribute App → App Store Connect → Upload. It appears in TestFlight\n'
  printf 'once Apple has processed it, usually 5–15 minutes.\n'
  exit 0
fi
[[ "$BUILT" -eq 0 ]] || fail "The build failed. The output above says why."

IPA="$(find "apps/$APP/build/ios/ipa" -name '*.ipa' -print -quit)"
[[ -n "$IPA" ]] || fail "No .ipa was produced. The archive step above says why."

step "Validating"
xcrun altool --validate-app -f "$IPA" -t ios \
  --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID" \
  || fail "Validation failed — fix it here rather than finding out after the upload."

step "Uploading to App Store Connect"
xcrun altool --upload-app -f "$IPA" -t ios \
  --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID"

printf '\n\033[32mUploaded %s %s (%s).\033[0m\n' "$APP" "$VERSION" "$BUILD_NUMBER"
printf 'Processing takes 5–15 minutes. It appears in TestFlight once Apple finishes.\n'
