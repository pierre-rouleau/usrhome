#!/bin/sh
# SH FILE: test-bin-more-utilities.sh
#
# Purpose   : Test more USRHOME utilities.
# Created   : Monday, December  7 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-07 12:45:10 EST, updated by Pierre Rouleau>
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

# Run from the repository root, like the existing utility tests.
USRHOME_DIR=$(pwd -P)
USRHOME_PRINT_ENABLED=1
USRHOME_STDERR_PRINT_TO_PIPE=1
TERM=xterm
LC_ALL=C
export USRHOME_DIR USRHOME_PRINT_ENABLED USRHOME_STDERR_PRINT_TO_PIPE TERM LC_ALL

work=$(mktemp -d "${TMPDIR:-/tmp}/usrhome-more-utils.XXXXXX")
trap 'rm -rf "$work"' 0
cd "$work"

# Capture the status before any other command changes it.
run_expect() {
    expected_exit=$1
    shift
    if "$@" > "$work/actual" 2> "$work/error"; then
        actual_exit=0
    else
        actual_exit=$?
    fi
    if [ "$actual_exit" -ne "$expected_exit" ]; then
        printf 'FAIL: expected exit %s, got %s: %s\n' \
            "$expected_exit" "$actual_exit" "$*" >&2
        exit 1
    fi
}

# showpath: preserve spaces and print each component.
USRHOME_TEST_PATH='/one:/path with spaces'
export USRHOME_TEST_PATH
run_expect 0 "$USRHOME_DIR/bin/showpath" USRHOME_TEST_PATH
printf '%s\n' '- /one' '- /path with spaces' > "$work/expected"
cmp "$work/expected" "$work/actual"
[ ! -s "$work/error" ]

# The LIB alias selects LIBPATH.
LIBPATH='/lib/one:/lib/two'
export LIBPATH
run_expect 0 "$USRHOME_DIR/bin/showpath" LIB
printf '%s\n' '- /lib/one' '- /lib/two' > "$work/expected"
cmp "$work/expected" "$work/actual"
[ ! -s "$work/error" ]

# A single MANPATH colon represents the default path.
MANPATH=:
export MANPATH
run_expect 0 "$USRHOME_DIR/bin/showpath" MAN
printf '%s\n' '- ' > "$work/expected"
cmp "$work/expected" "$work/actual"
[ ! -s "$work/error" ]

unset USRHOME_TEST_MISSING
run_expect 2 "$USRHOME_DIR/bin/showpath" USRHOME_TEST_MISSING
[ ! -s "$work/actual" ]
grep -F 'USRHOME_TEST_MISSING is not defined!' "$work/error" >/dev/null

USRHOME_TEST_PATH='/one::/two'
export USRHOME_TEST_PATH
run_expect 3 "$USRHOME_DIR/bin/showpath" USRHOME_TEST_PATH
grep -F 'has invalid empty entries!' "$work/error" >/dev/null

run_expect 1 "$USRHOME_DIR/bin/showpath" 'invalid-name'
[ ! -s "$work/actual" ]
grep -F 'Invalid environment variable name' "$work/error" >/dev/null

# files-in: include files, directories, and symbolic links, but not the root.
mkdir -p 'tree/sub'
: > 'tree/sub/some file'
ln -s 'sub/some file' 'tree/link'
run_expect 0 "$USRHOME_DIR/bin/files-in" tree
sort "$work/actual" > "$work/sorted"
printf '%s\n' 'tree/link' 'tree/sub' 'tree/sub/some file' > "$work/expected"
cmp "$work/expected" "$work/sorted"
[ ! -s "$work/error" ]

run_expect 1 "$USRHOME_DIR/bin/files-in" missing
[ ! -s "$work/actual" ]
grep -F 'no such file or directory' "$work/error" >/dev/null

run_expect 1 "$USRHOME_DIR/bin/files-in" tree unexpected
[ ! -s "$work/actual" ]
grep -F 'unexpected argument' "$work/error" >/dev/null

printf '%s\n' 'PASS: showpath and files-in tests'

# ----------------------------------------------------------------------------
