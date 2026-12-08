#!/bin/sh
# SH FILE: test-lint-sh.sh
#
# Purpose   : Test the lint-sh utility.
# Created   : Monday, December  7 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-07 12:33:57 EST, updated by Pierre Rouleau>
# ----------------------------------------------------------------------------
# Module Description
# ------------------
#
#


# ----------------------------------------------------------------------------
# Dependencies
# ------------
#
#


# ----------------------------------------------------------------------------
# Code
# ----
#
#

set -eu

USRHOME_DIR=$(pwd -P)
USRHOME_PRINT_ENABLED=1
USRHOME_STDERR_PRINT_TO_PIPE=1
TERM=xterm
export USRHOME_DIR USRHOME_PRINT_ENABLED USRHOME_STDERR_PRINT_TO_PIPE TERM

work=$(mktemp -d "${TMPDIR:-/tmp}/usrhome-lint-test.XXXXXX")
trap 'rm -rf "$work"' 0

printf '%s\n' '#!/bin/sh' 'printf "%s\n" ok' > "$work/clean"
printf '%s\n' '#!/bin/sh' 'cd /' > "$work/violation"
printf '%s\n' '#!/bin/sh' "echo \"\$(printf x)\"" > "$work/unsupported"
printf '%s\n' '#!/bin/sh' 'cd / || exit 1' > "$work/guarded"
printf '%s\n' '#!/bin/sh' 'cd /' "echo \"\$(printf x)\"" > "$work/mixed"

"$USRHOME_DIR/bin/lint-sh" -f "$work/clean" > "$work/output"
grep -F '# Internal diagnostics  : 0.' "$work/output" >/dev/null

if "$USRHOME_DIR/bin/lint-sh" -f "$work/violation" > "$work/output"; then
    printf '%s\n' 'FAIL: expected a lint violation' >&2
    exit 1
fi
grep -F 'UNCHECKED EXIT on cd' "$work/output" >/dev/null

"$USRHOME_DIR/bin/lint-sh" -q -f "$work/unsupported" > "$work/output"
grep -F '# Unsupported diagnostics: 1 in 1 files.' "$work/output" >/dev/null

if "$USRHOME_DIR/bin/lint-sh" -v -f "$work/unsupported" > "$work/output"; then
    printf '%s\n' 'FAIL: expected a parsing limitation' >&2
    exit 1
fi
grep -F 'UNSUPPORTED command substitution' "$work/output" >/dev/null

"$USRHOME_DIR/bin/lint-sh" -f "$work/guarded" > "$work/output"
grep -F '# Internal diagnostics  : 0.' "$work/output" >/dev/null
grep -F '# Unsupported diagnostics: 0 in 0 files.' "$work/output" >/dev/null

if "$USRHOME_DIR/bin/lint-sh" -q -f "$work/mixed" > "$work/output"; then
    printf '%s\n' 'FAIL: -q suppressed a lint violation' >&2
    exit 1
else
    test_exit_status=$?
fi
[ "$test_exit_status" -eq 1 ]
grep -F 'UNCHECKED EXIT on cd' "$work/output" >/dev/null
grep -F '# Internal diagnostics  : 1.' "$work/output" >/dev/null
grep -F '# Unsupported diagnostics: 1 in 1 files.' "$work/output" >/dev/null
if grep -F 'UNSUPPORTED command substitution' "$work/output" >/dev/null; then
    printf '%s\n' 'FAIL: -q printed the parsing limitation' >&2
    exit 1
fi

# ----------------------------------------------------------------------------
