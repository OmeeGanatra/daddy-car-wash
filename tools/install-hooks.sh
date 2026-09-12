#!/usr/bin/env bash
# Points git at tools/hooks so the hooks are version-controlled rather than
# living untracked in .git/hooks on one person's machine.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
git config core.hooksPath tools/hooks
echo "Hooks installed from tools/hooks."
