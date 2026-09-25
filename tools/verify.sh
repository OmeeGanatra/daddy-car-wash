#!/usr/bin/env bash
# Format, analyze and test the whole workspace.
#
# Uses plain dart/flutter rather than melos. Melos was forced out of the
# dependency tree by a genuine constraint conflict with custom_lint (D031), and
# once it is not a dependency its workspace detection depends on a resolved
# .dart_tool that CI does not reliably have. See DECISIONS.md D038.

set -euo pipefail
cd "$(dirname "$0")/.."

FAILED=0
step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

step "Format check"
dart format --output=none --set-exit-if-changed . || FAILED=1

step "Analyze"
dart analyze --fatal-infos --fatal-warnings . || FAILED=1

# Tests must run inside each package. A package is a Flutter one if anything in
# it depends on the Flutter SDK.
for pkg in packages/* apps/* tools/widgetbook; do
  [[ -f "$pkg/pubspec.yaml" ]] || continue
  # Skip packages with no tests yet. An empty test/ directory makes
  # `flutter test` fail, which is a worse signal than silence. find rather than
  # a glob, because macOS ships bash 3.2 and has no globstar.
  [[ -n "$(find "$pkg/test" -name '*_test.dart' -print -quit 2>/dev/null)" ]] ||
    continue

  if grep -q "sdk: flutter" "$pkg/pubspec.yaml"; then
    step "flutter test — $pkg"
    (cd "$pkg" && flutter test) || FAILED=1
  else
    step "dart test — $pkg"
    (cd "$pkg" && dart test) || FAILED=1
  fi
done

# Edge Functions are Deno, not Dart, so they need their own pass.
if command -v deno >/dev/null 2>&1; then
  step "Edge Function tests"
  deno test supabase/functions/ || FAILED=1

  step "Edge Function typecheck"
  find supabase/functions -name 'index.ts' -print0 |
    xargs -0 deno check || FAILED=1

  # The API gateway decides who every request is, so it is held to more than
  # the functions: formatted, linted, and every test run.
  step "API gateway"
  (cd infra/api && deno fmt --check && deno lint && deno check main.ts &&
    deno test --allow-net=127.0.0.1 --allow-env) || FAILED=1
else
  printf '\n\033[33mSkipping Edge Function checks: deno is not installed.\033[0m\n'
fi

# The ops console is TypeScript and has its own toolchain. Skipped rather than
# failed when its dependencies are not installed, so a Flutter-only checkout
# does not have to run pnpm to verify the Dart.
if [[ -d web/ops/node_modules ]]; then
  step "Ops console typecheck"
  (cd web/ops && pnpm typecheck) || FAILED=1

  step "Ops console lint"
  (cd web/ops && pnpm lint) || FAILED=1

  step "Ops console tests"
  (cd web/ops && pnpm test) || FAILED=1
else
  printf '\n\033[33mSkipping ops console checks: run `pnpm --dir web/ops install` first.\033[0m\n'
fi

step "Design-system lints"
dart run dcw_lints || FAILED=1

if [[ "$FAILED" -ne 0 ]]; then
  printf '\n\033[31mVerification failed.\033[0m\n'
  exit 1
fi
printf '\n\033[32mAll checks passed.\033[0m\n'
