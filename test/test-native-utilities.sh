#!/bin/sh
# SH FILE: test-native-utilities.sh
#
# Purpose   : Test shell native utilities.
# Created   : Monday, December  7 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-07 12:20:40 EST, updated by Pierre Rouleau>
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

work=$(mktemp -d "${TMPDIR:-/tmp}/usrhome-native-test.XXXXXX")
trap 'rm -rf "$work"' 0
mkdir "$work/tree" "$work/empty"

name='space and
newline'
file="$work/tree/$name"
: > "$file"
chmod 755 "$file"


# This calls an executable through its normal entry point and tests the host’s
# find with a filename containing a space and a newline:

"$USRHOME_DIR/bin/find-executable" -H "$work/tree" > "$work/actual"
printf '%s\n' "$file" > "$work/expected"
cmp "$work/expected" "$work/actual"

if "$USRHOME_DIR/bin/find-executable" -H "$work/empty" > "$work/actual"; then
    printf '%s\n' 'FAIL: expected no executable files' >&2
    exit 1
else
    test_exit_status=$?
fi
[ "$test_exit_status" -eq 1 ]
[ ! -s "$work/actual" ]

# ----------------------------------------------------------------------------
