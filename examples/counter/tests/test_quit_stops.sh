#!/usr/bin/env bash
# quit ends the session; later commands are not read.
# spec: Quit.ends
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
expect "inc\nquit\ninc\n" "1"
