#!/usr/bin/env bash
# dec at 0 stays at 0; dec after inc goes back down.
# spec: AtMin.pre, AtMin.out, Decrement.post, Decrement.out
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
expect "dec\ninc\ninc\ndec\ndec\ndec\n" "0\n1\n2\n1\n0\n0"
