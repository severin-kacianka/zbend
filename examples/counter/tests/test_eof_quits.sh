#!/usr/bin/env bash
# End of input ends the session, with or without a final newline.
# spec: Quit.ends
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
expect "inc\ninc" "1\n2"
expect "" ""
