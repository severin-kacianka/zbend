#!/usr/bin/env bash
# Twelve incs stop at MAX = 10 and keep answering 10.
# spec: AtMax.pre, AtMax.out, State.inv.max, Step.inv
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
expect "$(for _ in $(seq 12); do printf "inc\\\\n"; done)" "$(seq 10; echo 10; echo 10)"
