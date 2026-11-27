#!/usr/bin/env bash
# Runs every tests/test_*.sh against counter.bend (or --file PATH).
# Usage: tests/run.sh [--file PATH] [pattern]
set -uo pipefail

if [ "${1:-}" = "--file" ]; then
  [ -f "${2:-}" ] || { echo "error: no such file: ${2:-}" >&2; exit 1; }
  export GAME_FILE
  GAME_FILE="$(realpath "$2")"
  shift 2
fi

cd "$(dirname "${BASH_SOURCE[0]}")"

pattern="${1:-}"
pass=0; fail=0; failed_names=()
for t in test_*.sh; do
  case "$t" in
    *"$pattern"*) ;;
    *) continue ;;
  esac
  chmod +x "$t" 2>/dev/null || true
  printf '%-32s' "$t"
  if out=$(./"$t" 2>&1); then
    echo "PASS"; pass=$((pass + 1))
  else
    echo "FAIL"; echo "$out" | sed 's/^/    /'; fail=$((fail + 1)); failed_names+=("$t")
  fi
done

echo
echo "Results: $pass passed, $fail failed, 0 skipped"
if [ "$fail" -gt 0 ]; then
  printf 'Failed: %s\n' "${failed_names[*]}"
  exit 1
fi
