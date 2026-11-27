#!/usr/bin/env bash
# inc answers with the incremented value; show repeats it.
# spec: Increment.post, Increment.out, Show.out
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
expect "inc\ninc\nshow\n" "1\n2\n2"
