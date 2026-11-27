#!/usr/bin/env bash
# An unknown command is reported and ignored.
# spec: Step.total
set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
expect "foo\nshow\n" "unknown command: foo\n0"
