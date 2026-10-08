#!/usr/bin/env bash
# Install a release build on a physically or wirelessly attached iPhone.
#
#   ./tools/run-on-phone.sh customer              the stack on this Mac, over Wi-Fi
#   ./tools/run-on-phone.sh customer --staging    the hosted API, signing in by SMS
#
# Signed with the Apple Development certificate already in the keychain, so no
# Apple Developer Program is needed. The app survives as long as that
# certificate does — seven days on a free Apple account, a year on a paid one.
# See DECISIONS.md D142 and D144.
#
# Without --staging the build is the dev flavour, pointed at the Supabase
# running on this Mac over the LAN and signed in as a seeded profile. With it,
# the build is staging: .env.staging, the API on Cloud Run, and a real phone
# number — which works anywhere the phone has signal, not only on this Wi-Fi.
#
# For a build testers install themselves, use tools/testflight.sh.

set -euo pipefail
cd "$(dirname "$0")/.."

APP="${1:-customer}"
MODE="${2:-}"
if [[ "$APP" != "customer" && "$APP" != "washer" ]] ||
  [[ -n "$MODE" && "$MODE" != "--staging" ]]; then
  echo "usage: $0 customer|washer [--staging]" >&2
  exit 64
fi

fail() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }
step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

DEFINES=()

if [[ "$MODE" == "--staging" ]]; then
  [[ -f .env.staging ]] || fail "No .env.staging. Copy .env.staging.example and fill it in."
  # The production entry point: the hosted API without the STAGING ribbon
  # (D156).
  ENTRY=lib/main_prod.dart
  while IFS='=' read -r key value; do
    [[ "$key" =~ ^DCW_ ]] || continue
    DEFINES+=("--dart-define=$key=$value")
  done < .env.staging
  API="$(grep '^DCW_SUPABASE_URL=' .env.staging | cut -d= -f2-)"

  step "Checking the phone can reach the API"
  case "$API" in
    *127.0.0.1*|*localhost*) fail "DCW_SUPABASE_URL in .env.staging points at this Mac." ;;
  esac
  curl -fsS -o /dev/null --max-time 20 "$API/health" ||
    fail "The API is not answering at $API. Deploy it with tools/deploy-api.sh."
  printf 'The API is up at %s.\n' "$API"
else
  [[ -f .env.local ]] || fail "No .env.local. See the 'Run an app' section of README.md."
  ENTRY=lib/main_dev.dart

  # The phone is not this machine, so localhost is not the database. Everything
  # else in .env.local is already right.
  LAN_IP="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 || true)"
  [[ -n "$LAN_IP" ]] || fail "No LAN address on en0/en1. Is Wi-Fi on?"

  while IFS='=' read -r key value; do
    [[ "$key" =~ ^DCW_ ]] || continue
    if [[ "$key" == "DCW_SUPABASE_URL" ]]; then
      value="${value//127.0.0.1/$LAN_IP}"
      value="${value//localhost/$LAN_IP}"
    fi
    DEFINES+=("--dart-define=$key=$value")
  done < .env.local

  step "Checking the phone can reach this Mac"
  if ! curl -sS -o /dev/null --max-time 5 "http://$LAN_IP:54321/rest/v1/"; then
    fail "Supabase is not answering on $LAN_IP:54321. Run 'supabase start' first."
  fi
  printf 'Supabase is up on %s. The phone must be on the same Wi-Fi.\n' "$LAN_IP"
fi

DEVICE="$(flutter devices --machine 2>/dev/null \
  | python3 -c '
import json, sys
for d in json.load(sys.stdin):
    if d.get("targetPlatform", "").startswith("ios") and not d.get("emulator"):
        print(d["id"]); break
')"
[[ -n "$DEVICE" ]] || fail "No iPhone found. Plug one in, or pair it for wireless debugging in Xcode → Devices."

step "Installing $APP ($ENTRY) on $DEVICE"
cd "apps/$APP"
exec flutter run --release -d "$DEVICE" -t "$ENTRY" "${DEFINES[@]}"
