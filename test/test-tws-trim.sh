#!/bin/sh
# SH FILE: test-tws-trim.sh
#
# Purpose   : Test tws-trim utility.
# Created   : Wednesday, December 16 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-16 15:13:28 EST, updated by Pierre Rouleau>
# ----------------------------------------------------------------------------
# Module Description
# ------------------
#
# Test the tws-trim utility: run from the repository root.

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
LC_ALL=C
export USRHOME_DIR USRHOME_PRINT_ENABLED USRHOME_STDERR_PRINT_TO_PIPE TERM LC_ALL

work=$(mktemp -d "${TMPDIR:-/tmp}/tws-trim-test.XXXXXX")
trap 'rm -rf "$work"' 0

file="$work/input"
tool="$USRHOME_DIR/bin/tws-trim"

run_expect() {
    expected_status=$1
    shift
    if "$@" >"$work/out" 2>"$work/err"; then
        actual_status=0
    else
        actual_status=$?
    fi
    if [ "$actual_status" -ne "$expected_status" ]; then
        printf 'Expected status %s, got %s\n' "$expected_status" "$actual_status" >&2
        exit 1
    fi
}

# Include spaces, tabs, and a CRLF line.
printf 'clean\nspace \t\ncr \r\n' >"$file"
cp "$file" "$work/original"
printf 'clean\nspace\ncr\r\n' >"$work/trimmed"

# Default mode writes trimmed text to stdout and leaves the input unchanged.
run_expect 1 "$tool" "$file"
cmp "$work/trimmed" "$work/out"
cmp "$work/original" "$file"
printf '%s:2: trailing whitespace\n%s:3: trailing whitespace\n' \
    "$file" "$file" >"$work/expected-err"
cmp "$work/expected-err" "$work/err"

run_expect 1 "$tool" --quiet "$file"
cmp "$work/trimmed" "$work/out"
[ ! -s "$work/err" ]
cmp "$work/original" "$file"

# Check mode reports line numbers and leaves the input unchanged.
run_expect 1 "$tool" --check "$file"
printf '%s:2\n%s:3\n' "$file" "$file" >"$work/expected-out"
cmp "$work/expected-out" "$work/out"
[ ! -s "$work/err" ]
cmp "$work/original" "$file"

# Quiet check mode keeps the exit status but suppresses line numbers.
run_expect 1 "$tool" --check --quiet "$file"
[ ! -s "$work/out" ]
[ ! -s "$work/err" ]

# In-place mode replaces the input and reports changes on stderr.
run_expect 1 "$tool" --in-place "$file"
[ ! -s "$work/out" ]
printf '%s:2: stripped trailing whitespace\n%s:3: stripped trailing whitespace\n' \
    "$file" "$file" >"$work/expected-err"
cmp "$work/expected-err" "$work/err"
cmp "$work/trimmed" "$file"

run_expect 0 "$tool" "$file"
cmp "$work/trimmed" "$work/out"
[ ! -s "$work/err" ]

run_expect 0 "$tool" --check "$file"
[ ! -s "$work/out" ]
[ ! -s "$work/err" ]

# ----------------------------------------------------------------------------
