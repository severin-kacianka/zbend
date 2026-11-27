#!/usr/bin/env bash
# The program at least type-checks.
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
[ "${GAME_FILE##*.}" = bend ] || exit 0
bend "$GAME_FILE" --check-only >/dev/null 2>&1 || fail "does not type-check"
