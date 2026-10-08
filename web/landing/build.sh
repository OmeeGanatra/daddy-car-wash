#!/usr/bin/env bash
# Wraps each page in content/ with the shared header and footer into public/.
# The home page, public/index.html, is written by hand.
set -euo pipefail
cd "$(dirname "$0")"
title() {
  case "$1" in
    privacy) echo "Privacy policy" ;;
    terms) echo "Terms of service" ;;
    partner-terms) echo "Partner terms" ;;
    support) echo "Support" ;;
    delete-account) echo "Delete your account" ;;
    *) echo "WASHIT" ;;
  esac
}
for page in content/*.html; do
  name="$(basename "$page" .html)"
  { sed "s/{{TITLE}}/$(title "$name")/" parts/head.html; cat "$page"; cat parts/foot.html; } > "public/$name.html"
done
