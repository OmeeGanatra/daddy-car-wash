#!/usr/bin/env bash
# Regenerate every app icon from DcwMark.
#
# Rasterising a path needs a Flutter engine for dart:ui, and `flutter test` is
# the only host that provides one without booting a device — so the generator
# is a test, gated on this variable so verify.sh does not rewrite binaries on
# every run. See DECISIONS.md D141.

set -euo pipefail
cd "$(dirname "$0")/.."

printf '\n\033[1m==> Painting icons\033[0m\n'
(cd packages/dcw_ui && DCW_WRITE_ICONS=1 flutter test test/generate_icons_test.dart)

printf '\n\033[1m==> What changed\033[0m\n'
git status --short -- apps android

printf '\n\033[32mIcons regenerated. Commit them with the change that moved the palette.\033[0m\n'
