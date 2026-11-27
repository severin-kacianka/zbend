#!/usr/bin/env bash
# Shared helpers for the counter test suite: each test pipes a command
# script into the program under test and compares the printed lines.

COUNTER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GAME_FILE="${GAME_FILE:-counter.bend}"
case "$GAME_FILE" in
  /*) ;;
  *)  GAME_FILE="$COUNTER_DIR/$GAME_FILE" ;;
esac

fail() { echo "FAIL: $*" >&2; exit 1; }

# run_counter INPUT: feeds INPUT (printf %b) to the program, prints its stdout
run_counter() {
  printf '%b' "$1" | (cd "$COUNTER_DIR" && bend "$GAME_FILE" 2>&1)
}

# expect INPUT EXPECTED: runs and compares the whole output
expect() {
  local got
  got=$(run_counter "$1")
  [ "$got" = "$(printf '%b' "$2")" ] || fail "for input $(printf '%q' "$1"): expected $(printf '%q' "$2"), got $(printf '%q' "$got")"
}
