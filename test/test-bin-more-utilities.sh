#!/usr/bin/env bash
# SH FILE: test-bin-more-utilities.sh
#
# Purpose   : Test more USRHOME utilities.
# Created   : Monday, December  7 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-15 22:21:28 EST, updated by Pierre Rouleau>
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

# ----------------------------------------------------------------------------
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

# ----------------------------------------------------------------------------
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
# echo-grep: matching and non-matching input.
printf '%s\n' 'first line' 'needle here' > "$work/search file.txt"
run_expect 0 "$USRHOME_DIR/bin/echo-grep" needle "$work/search file.txt"
printf '%s\n' "---- INSIDE: $work/search file.txt :" '2:needle here' > "$work/expected"
cmp "$work/expected" "$work/actual"
[ ! -s "$work/error" ]

run_expect 1 "$USRHOME_DIR/bin/echo-grep" absent "$work/search file.txt"
printf '%s\n' "---- INSIDE: $work/search file.txt :" > "$work/expected"
cmp "$work/expected" "$work/actual"
[ ! -s "$work/error" ]

run_expect 1 "$USRHOME_DIR/bin/echo-grep" one two three
[ ! -s "$work/actual" ]
grep -F 'Too many arguments passed to echo-grep' "$work/error" >/dev/null

# ----------------------------------------------------------------------------
# find-py: include Python extensions and exclude unrelated files.

mkdir -p "$work/python tree"
python_tree=$(cd -P "$work/python tree" && pwd -P) || exit 1

: > "$python_tree/one.py"
: > "$python_tree/two.pyw"
: > "$python_tree/ignore.txt"

run_expect 0 "$USRHOME_DIR/bin/find-py" "$python_tree"
sort "$work/actual" > "$work/sorted"
printf '%s\n' "$python_tree/one.py" \
    "$python_tree/two.pyw" > "$work/expected"
cmp "$work/expected" "$work/sorted"
[ ! -s "$work/error" ]


run_expect 1 "$USRHOME_DIR/bin/find-py" '   '
[ ! -s "$work/actual" ]
grep -F 'Directory name is missing, empty, or whitespace-only.' "$work/error" >/dev/null

printf '%s\n' 'PASS: utility tests'

# ----------------------------------------------------------------------------
# find-perl: reject an invalid directory and incompatible arguments.
run_expect 1 "$USRHOME_DIR/bin/find-perl" "$work/no-such-perl-dir"
[ ! -s "$work/actual" ]
grep -F 'find-perl: not a valid directory:' "$work/error" >/dev/null

run_expect 1 "$USRHOME_DIR/bin/find-perl" -P "$work/tree"
[ ! -s "$work/actual" ]
grep -F 'find-perl: no extra DIR with --only-system-perl' "$work/error" >/dev/null

run_expect 0 "$USRHOME_DIR/bin/find-perl" --help
grep -F 'Usage: find-perl -h|--help' "$work/actual" >/dev/null
[ ! -s "$work/error" ]

printf '%s\n' 'PASS: utility tests'

# ----------------------------------------------------------------------------
# Test argument forwarding without invoking the host's ls or rpm.
mockbin="$work/mockbin"
mkdir "$mockbin"
for mock_command in ls rpm; do
    cat > "$mockbin/$mock_command" <<'SH'
#!/bin/sh
printf '%s\n' called >> "$MOCK_LOG"
printf 'arg=<%s>\n' "$@"
exit "${MOCK_EXIT-0}"
SH
    chmod +x "$mockbin/$mock_command"
done

for utility in withh-ls withh-rpm; do
    mock_log="$work/$utility.log"

    # With no arguments, the wrapper must not invoke the command.
    rm -f "$mock_log"
    run_expect 0 env PATH="$mockbin:$PATH" MOCK_LOG="$mock_log" \
        "$USRHOME_DIR/bin/$utility"
    [ ! -s "$work/actual" ]
    [ ! -s "$work/error" ]
    [ ! -e "$mock_log" ]

    # The last argument is the header; all arguments reach the command.
    run_expect 0 env PATH="$mockbin:$PATH" MOCK_LOG="$mock_log" \
        "$USRHOME_DIR/bin/$utility" -l 'file with spaces'
    printf '\n%s\n%s\n%s\n' \
        '-----------: file with spaces' \
        'arg=<-l>' 'arg=<file with spaces>' > "$work/expected"
    cmp "$work/expected" "$work/actual"
    [ ! -s "$work/error" ]
    printf '%s\n' called > "$work/expected-log"
    cmp "$work/expected-log" "$mock_log"

    # The wrapper must return the command's failure status.
    run_expect 7 env PATH="$mockbin:$PATH" MOCK_LOG="$mock_log" \
        MOCK_EXIT=7 "$USRHOME_DIR/bin/$utility" 'file with spaces'
    printf '\n%s\n%s\n' \
        '-----------: file with spaces' \
        'arg=<file with spaces>' > "$work/expected"
    cmp "$work/expected" "$work/actual"
    [ ! -s "$work/error" ]
done

# ----------------------------------------------------------------------------
# eol-chk: report CRLF lines and a missing final newline.
(
    cd "$USRHOME_DIR/test/data/eol-chk" || exit 1
    run_expect 1 "$USRHOME_DIR/bin/eol-chk" -nv -f lf f1.txt
)

printf '%s\n' \
    'f1.txt:11: CRLF' \
    'f1.txt:14: CRLF' \
    'f1.txt:32: NO_EOL' > "$work/expected"

cmp "$work/expected" "$work/actual"
[ ! -s "$work/error" ]

# CR-only lines are valid endings and retain their logical line numbers.
(
    cd "$USRHOME_DIR/test/data/eol-chk" || exit 1
    run_expect 0 "$USRHOME_DIR/bin/eol-chk" -n -f cr cr_f1.txt
    [ ! -s "$work/actual" ]
    [ ! -s "$work/error" ]

    run_expect 1 "$USRHOME_DIR/bin/eol-chk" -n -f lf cr_f1.txt
    printf '%s\n' 'cr_f1.txt:1: CR' 'cr_f1.txt:2: CR' > "$work/expected"
    cmp "$work/expected" "$work/actual"
    [ ! -s "$work/error" ]

    run_expect 0 "$USRHOME_DIR/bin/eol-chk" -v cr_f1.txt
    printf '%s\n' 'cr_f1.txt: consistent (CR: LF=0, CRLF=0, CR=2)' > "$work/expected"
    cmp "$work/expected" "$work/actual"
    [ ! -s "$work/error" ]
)

# Build additional byte-exact examples in the temporary test directory.
printf 'a\rb\nc\r\nd\r' > "$work/eol-mixed"
printf 'a\r\nb\r\n' > "$work/eol-crlf"
printf 'a\r\nb' > "$work/eol-no-end"
: > "$work/eol-empty"

run_expect 1 "$USRHOME_DIR/bin/eol-chk" -n -f lf "$work/eol-mixed"
printf '%s\n' "$work/eol-mixed:1: CR" "$work/eol-mixed:3: CRLF" \
    "$work/eol-mixed:4: CR" > "$work/expected"
cmp "$work/expected" "$work/actual"
[ ! -s "$work/error" ]

run_expect 0 "$USRHOME_DIR/bin/eol-chk" -n -f crlf "$work/eol-crlf"
[ ! -s "$work/actual" ]
[ ! -s "$work/error" ]

# An empty file must not affect the final-byte check for the next file.
run_expect 1 "$USRHOME_DIR/bin/eol-chk" -n -f crlf \
    "$work/eol-crlf" "$work/eol-empty" "$work/eol-no-end"
printf '%s\n' "$work/eol-no-end:2: NO_EOL" > "$work/expected"
cmp "$work/expected" "$work/actual"
[ ! -s "$work/error" ]

# ----------------------------------------------------------------------------
