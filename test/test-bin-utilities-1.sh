#!/usr/bin/env bash
# SH FILE: test-bin-utilities-1.sh
#
# Purpose   : Test USRHOME bin utilities.
# Created   : Monday, December  7 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-07 18:26:01 EST, updated by Pierre Rouleau>
# ----------------------------------------------------------------------------
# Module Description
# ------------------
#
#  Test:
# - shell-age,
# - ssh-agent-isit-running
# - show-perl-inc
# - usrhome-env
# - withh-ls and withh-rpm
# - show-binutils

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

# Test selected USRHOME bin utilities.
#
# Run from the repository root.

set -eu

USRHOME_DIR=$(pwd -P)
USRHOME_PRINT_ENABLED=1
USRHOME_STDERR_PRINT_TO_PIPE=1
TERM=xterm
LC_ALL=C
export USRHOME_DIR USRHOME_PRINT_ENABLED USRHOME_STDERR_PRINT_TO_PIPE
export TERM LC_ALL

# Do not inherit the guard for the sourced print functions.
unset USRHOME__PRINT_UTILITIES_SOURCED

work=$(mktemp -d "${TMPDIR:-/tmp}/usrhome-named-utils.XXXXXX")

cleanup() {
    cleanup_exit=$?
    if [ "$cleanup_exit" -ne 0 ]; then
        printf 'Last tested command: %s\n' "${test_command-<none>}" >&2
        if [ -s "$work/actual" ]; then
            printf '%s\n' '--- Last captured stdout ---' >&2
            cat "$work/actual" >&2 || :
        fi
        if [ -s "$work/error" ]; then
            printf '%s\n' '--- Last captured stderr ---' >&2
            cat "$work/error" >&2 || :
        fi
    fi
    rm -rf "$work"
}
trap cleanup 0



HOME="$work/home"
export HOME
mkdir -p "$HOME"

original_path=$PATH
mockbin="$work/mockbin"
mkdir "$mockbin"

run_expect() {
    expected_exit=$1
    shift
    test_command=$*

    if "$@" > "$work/actual" 2> "$work/error"; then
        actual_exit=0
    else
        actual_exit=$?
    fi

    if [ "$actual_exit" -ne "$expected_exit" ]; then
        printf 'FAIL: expected exit %s, got %s: %s\n' \
            "$expected_exit" "$actual_exit" "$*" >&2
        cat "$work/error" >&2
        exit 1
    fi
}

# Mock the platform and time commands used by shell-age.
cat > "$mockbin/uname" <<'SH'
#!/bin/sh
printf '%s\n' "$MOCK_OS"
SH

cat > "$mockbin/date" <<'SH'
#!/bin/sh
case "$*" in
    '+%s')
        if [ "${MOCK_DATE_FAIL-0}" = 1 ]; then
            printf '%s\n' 'mock date failure' >&2
            exit 1
        fi
        printf '%s\n' 100000
        ;;
    '-d@90061 -u +%Hh%Mm%Ss')
        printf '%s\n' '01h01m01s'
        ;;
    *)
        printf 'Unexpected date arguments: %s\n' "$*" >&2
        exit 1
        ;;
esac
SH

cp "$mockbin/date" "$mockbin/gdate"

# Mock ps. The additional lines exercise the utility's filters.
cat > "$mockbin/ps" <<'SH'
#!/bin/sh
printf 'ps <%s>\n' "$*" >> "$MOCK_PS_LOG"

printf '%s\n' \
    'user grep ssh-agent' \
    'user emacs ssh-agent' \
    'user ssh-agent-isit-running'

case "$MOCK_AGENTS" in
    0) ;;
    1) printf '%s\n' 'user 101 ssh-agent' ;;
    2) printf '%s\n' 'user 101 ssh-agent' 'user 102 ssh-agent' ;;
    *) exit 1 ;;
esac
SH

# Mock Perl and record its arguments.
cat > "$mockbin/perl" <<'SH'
#!/bin/sh
printf '%s\n' "$@" > "$MOCK_PERL_ARGS"

if [ "${MOCK_EXIT-0}" != 0 ]; then
    printf '%s\n' 'mock perl failure' >&2
    exit "$MOCK_EXIT"
fi

printf '%s\n' 'mock Perl include path'
SH

# Mock ls and rpm for the header wrappers.
for mock_command in ls rpm; do
    cat > "$mockbin/$mock_command" <<'SH'
#!/bin/sh
printf '%s\n' called >> "$MOCK_LOG"
printf 'arg=<%s>\n' "$@"

if [ "${MOCK_EXIT-0}" != 0 ]; then
    printf '%s\n' 'mock command failure' >&2
    exit "$MOCK_EXIT"
fi
SH
done

chmod +x "$mockbin/uname" "$mockbin/date" "$mockbin/gdate" \
    "$mockbin/ps" "$mockbin/perl" "$mockbin/ls" "$mockbin/rpm"

mock_path="$mockbin:$original_path"

# ---------------------------------------------------------------------------
# shell-age

USRHOME_SHELL_OPEN_DATE='fixed date'
USRHOME_SHELL_OPEN_TIME=9939
USRHOME_USE_HOMEBREW=1
export USRHOME_SHELL_OPEN_DATE USRHOME_SHELL_OPEN_TIME
export USRHOME_USE_HOMEBREW

# Do not inherit values that could affect the Darwin branch.
unset end_time duration duration_formatted

printf '%s\n' \
    'Shell opened: fixed date' \
    'Shell age   : 1 day, 01h01m01s' > "$work/expected"

for test_os in Linux Darwin FreeBSD OpenBSD NetBSD DragonFly; do
    run_expect 0 env PATH="$mock_path" MOCK_OS="$test_os" \
        "$USRHOME_DIR/bin/shell-age"
    cmp "$work/expected" "$work/actual"
    [ ! -s "$work/error" ]
done

printf '%s\n' 'Shell opened: fixed date' > "$work/expected"

USRHOME_SHELL_OPEN_TIME=invalid
export USRHOME_SHELL_OPEN_TIME
run_expect 2 env PATH="$mock_path" MOCK_OS=FreeBSD \
    "$USRHOME_DIR/bin/shell-age"
cmp "$work/expected" "$work/actual"
printf '%s\n' \
    '*** ERROR:   shell-age: USRHOME_SHELL_OPEN_TIME must contain epoch seconds.' \
    > "$work/expected-error"
cmp "$work/expected-error" "$work/error"

USRHOME_SHELL_OPEN_TIME=100001
export USRHOME_SHELL_OPEN_TIME
run_expect 2 env PATH="$mock_path" MOCK_OS=FreeBSD \
    "$USRHOME_DIR/bin/shell-age"
cmp "$work/expected" "$work/actual"
printf '%s\n' \
    '*** ERROR:   shell-age: current time precedes shell start time.' \
    > "$work/expected-error"
cmp "$work/expected-error" "$work/error"

USRHOME_SHELL_OPEN_TIME=9939
export USRHOME_SHELL_OPEN_TIME
run_expect 2 env PATH="$mock_path" MOCK_OS=FreeBSD MOCK_DATE_FAIL=1 \
    "$USRHOME_DIR/bin/shell-age"
cmp "$work/expected" "$work/actual"
printf '%s\n' 'mock date failure' > "$work/expected-error"
cmp "$work/expected-error" "$work/error"

USRHOME_USE_HOMEBREW=0
export USRHOME_USE_HOMEBREW
run_expect 2 env PATH="$mock_path" MOCK_OS=Darwin \
    "$USRHOME_DIR/bin/shell-age"
cmp "$work/expected" "$work/actual"
printf '%s\n' \
    '*** ERROR:   shell-age ERROR: on macOS, gdate must be available; it is not.' \
    > "$work/expected-error"
cmp "$work/expected-error" "$work/error"

# ---------------------------------------------------------------------------
# ssh-agent-isit-running

MOCK_PS_LOG="$work/ps.log"
export MOCK_PS_LOG

for test_os in Linux Darwin FreeBSD OpenBSD NetBSD DragonFly; do
    case "$test_os" in
        Linux) first_ps='ps <-ux>' ;;
        *) first_ps='ps <aux>' ;;
    esac

    : > "$MOCK_PS_LOG"
    run_expect 1 env PATH="$mock_path" MOCK_OS="$test_os" MOCK_AGENTS=0 \
        "$USRHOME_DIR/bin/ssh-agent-isit-running"
    printf '%s\n' 'The ssh-agent does not seem to be running!' > "$work/expected"
    cmp "$work/expected" "$work/actual"
    [ ! -s "$work/error" ]
    printf '%s\n' "$first_ps" > "$work/expected-log"
    cmp "$work/expected-log" "$MOCK_PS_LOG"

    : > "$MOCK_PS_LOG"
    run_expect 0 env PATH="$mock_path" MOCK_OS="$test_os" MOCK_AGENTS=1 \
        "$USRHOME_DIR/bin/ssh-agent-isit-running"
    printf '%s\n' \
        'One ssh-agent appears to be running:' \
        'user 101 ssh-agent' > "$work/expected"
    cmp "$work/expected" "$work/actual"
    [ ! -s "$work/error" ]
    printf '%s\n' "$first_ps" 'ps <aux>' > "$work/expected-log"
    cmp "$work/expected-log" "$MOCK_PS_LOG"

    : > "$MOCK_PS_LOG"
    run_expect 2 env PATH="$mock_path" MOCK_OS="$test_os" MOCK_AGENTS=2 \
        "$USRHOME_DIR/bin/ssh-agent-isit-running"
    printf '%s\n' \
        'There seems to be several ssh-agent running!' \
        'You may want to stop all but one of them.' \
        'user 101 ssh-agent' \
        'user 102 ssh-agent' > "$work/expected"
    cmp "$work/expected" "$work/actual"
    [ ! -s "$work/error" ]
    printf '%s\n' "$first_ps" 'ps <aux>' > "$work/expected-log"
    cmp "$work/expected-log" "$MOCK_PS_LOG"
done

: > "$MOCK_PS_LOG"
run_expect 3 env PATH="$mock_path" MOCK_OS=Unsupported MOCK_AGENTS=0 \
    "$USRHOME_DIR/bin/ssh-agent-isit-running"
[ ! -s "$work/actual" ]
[ ! -s "$MOCK_PS_LOG" ]
printf '%s\n\t%s\n' \
    '*** ERROR:   ssh-agent-isit-running does not support Unsupported' \
    ' Please report a bug in the project' > "$work/expected-error"
cmp "$work/expected-error" "$work/error"

# ---------------------------------------------------------------------------
# show-perl-inc

MOCK_PERL_ARGS="$work/perl-args"
export MOCK_PERL_ARGS

run_expect 0 env PATH="$mock_path" "$USRHOME_DIR/bin/show-perl-inc"
printf '%s\n' 'mock Perl include path' > "$work/expected"
cmp "$work/expected" "$work/actual"
[ ! -s "$work/error" ]
printf '%s\n' '-e' 'print join("\n", @INC), "\n";' > "$work/expected-args"
cmp "$work/expected-args" "$MOCK_PERL_ARGS"

run_expect 7 env PATH="$mock_path" MOCK_EXIT=7 \
    "$USRHOME_DIR/bin/show-perl-inc"
[ ! -s "$work/actual" ]
printf '%s\n' 'mock perl failure' > "$work/expected-error"
cmp "$work/expected-error" "$work/error"
cmp "$work/expected-args" "$MOCK_PERL_ARGS"

# ---------------------------------------------------------------------------
# usrhome-env

run_expect 0 env -i PATH=/usr/bin:/bin LC_ALL=C \
    USRHOME_Z=last USRHOME_A=first OTHER=value \
    "$USRHOME_DIR/bin/usrhome-env"
printf '%s\n' 'USRHOME_A=first' 'USRHOME_Z=last' > "$work/expected"
cmp "$work/expected" "$work/actual"
[ ! -s "$work/error" ]

run_expect 0 env -i PATH=/usr/bin:/bin LC_ALL=C \
    "$USRHOME_DIR/bin/usrhome-env"
[ ! -s "$work/actual" ]
[ ! -s "$work/error" ]

# ---------------------------------------------------------------------------
# withh-ls and withh-rpm

for utility in withh-ls withh-rpm; do
    MOCK_LOG="$work/$utility.log"
    export MOCK_LOG
    rm -f "$MOCK_LOG"

    run_expect 0 env PATH="$mock_path" "$USRHOME_DIR/bin/$utility"
    [ ! -s "$work/actual" ]
    [ ! -s "$work/error" ]
    [ ! -f "$MOCK_LOG" ]

    run_expect 0 env PATH="$mock_path" \
        "$USRHOME_DIR/bin/$utility" -l 'file with spaces'
    printf '\n%s\n%s\n%s\n' \
        '-----------: file with spaces' \
        'arg=<-l>' \
        'arg=<file with spaces>' > "$work/expected"
    cmp "$work/expected" "$work/actual"
    [ ! -s "$work/error" ]
    printf '%s\n' called > "$work/expected-log"
    cmp "$work/expected-log" "$MOCK_LOG"

    : > "$MOCK_LOG"
    run_expect 7 env PATH="$mock_path" MOCK_EXIT=7 \
        "$USRHOME_DIR/bin/$utility" 'file with spaces'
    printf '\n%s\n%s\n' \
        '-----------: file with spaces' \
        'arg=<file with spaces>' > "$work/expected"
    cmp "$work/expected" "$work/actual"
    printf '%s\n' 'mock command failure' > "$work/expected-error"
    cmp "$work/expected-error" "$work/error"
    cmp "$work/expected-log" "$MOCK_LOG"
done

# ---------------------------------------------------------------------------
# show-binutils
#
# Its executable entry point uses /usr/bin/env bash. Provide Bash and only
# the commands needed for this test in a separate PATH.

if bash_path=$(command -v bash 2>/dev/null); then
    binutils_path="$work/binutils-path"
    mkdir "$binutils_path"
    ln -s "$bash_path" "$binutils_path/bash"

    cat > "$binutils_path/ar" <<'SH'
#!/bin/sh
exit 0
SH

    cat > "$binutils_path/ls" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$MOCK_LS_ARGS"
printf 'metadata for %s\n' "$2"
SH

    chmod +x "$binutils_path/ar" "$binutils_path/ls"
    MOCK_LS_ARGS="$work/binutils-ls-args"
    export MOCK_LS_ARGS

    run_expect 0 env PATH="$binutils_path" \
        "$USRHOME_DIR/bin/show-binutils"
    [ ! -s "$work/error" ]

    : > "$work/expected"
    for command_name in \
        addr2line ar as c++filt dlltool elfedit gold gprof ld nlmconv \
        nm objcopy objdump pprofng ranlib readelf size strings strip \
        windmc windres
    do
        if [ "$command_name" = ar ]; then
            printf '%-10s   : metadata for %s\n' \
                "$command_name" "$binutils_path/ar" >> "$work/expected"
        else
            printf '%-10s   : not available\n' \
                "$command_name" >> "$work/expected"
        fi
    done
    cmp "$work/expected" "$work/actual"

    printf '%s\n' '-l' "$binutils_path/ar" > "$work/expected-args"
    cmp "$work/expected-args" "$MOCK_LS_ARGS"
else
    printf '%s\n' 'SKIP: show-binutils requires Bash'
fi

printf '%s\n' 'PASS: named utility tests completed; see any skips above'

# ----------------------------------------------------------------------------
