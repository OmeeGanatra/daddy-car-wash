#!/usr/bin/env bash
# Install a release build on a physically or wirelessly attached iPhone.
#
#   ./tools/run-on-phone.sh customer
#   ./tools/run-on-phone.sh washer
#
# The fast path to "it is on my phone": signed with the Apple Development
# certificate already in the keychain, pointed at the Supabase running on this
# Mac over the LAN. No Apple Developer Program, no hosted backend. The app
# survives as long as that certificate does — seven days on a free Apple
# account, a year on a paid one. See DECISIONS.md D142.
#
# For a build that works away from this network, use tools/testflight.sh.

set -euo pipefail
cd "$(dirname "$0")/.."

APP="${1:-customer}"
if [[ "$APP" != "customer" && "$APP" != "washer" ]]; then
  echo "usage: $0 customer|washer" >&2
  exit 64
fi

fail() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }
step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

[[ -f .env.local ]] || fail "No .env.local. See the 'Run an app' section of README.md."

# The phone is not this machine, so localhost is not the database. Everything
# else in .env.local is already right.
LAN_IP="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 || true)"
[[ -n "$LAN_IP" ]] || fail "No LAN address on en0/en1. Is Wi-Fi on?"

DEFINES=()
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

DEVICE="$(flutter devices --machine 2>/dev/null \
  | python3 -c '
import json, sys
for d in json.load(sys.stdin):
    if d.get("targetPlatform", "").startswith("ios") and not d.get("emulator"):
        print(d["id"]); break
')"
[[ -n "$DEVICE" ]] || fail "No iPhone found. Plug one in, or pair it for wireless debugging in Xcode → Devices."

step "Installing $APP on $DEVICE"
cd "apps/$APP"
exec flutter run --release -d "$DEVICE" -t lib/main_dev.dart "${DEFINES[@]}"
