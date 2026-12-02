# SH Configuration FILE: profile.sh
# shellcheck shell=sh
#
# Purpose   : ~/.profile - Sourced in login shell
# Created   : Sunday, April  7 2024.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-01 20:29:17 EST, updated by Pierre Rouleau>
# ----------------------------------------------------------------------------
# Description
# -----------
#
# This file, normally identified by the ~/.profile symbolic link,
# is the POSIX profile configuration entry point for login shells.
#
# It is used by the following shells:
#
# - ash (and BusyBox)
# - bash
# - dash
# - ksh
# - sh
#
#
#
# How the ~/.profile file is used:
# -------------------------------
#
# ===================== ================================= ==================================== ==============================================================
# Session Type          Triggered by                      ksh Behavior                         bash Behavior
# ===================== ================================= ==================================== ==============================================================
# Interactive Login     • SSH login                       1. /etc/profile                      1. /etc/profile
#                       • Text console (TTY) login        2. ~/.profile                        2. First found of: ~/.bash_profile, ~/.bash_login, or ~/.profile
#                       • ksh -l / bash -l                3. $ENV (~/.kshrc)                      (Does not read ~/.bashrc automatically)
#                       • macOS Terminal.app (default)
#
#
# Interactive Non-Login • Most Linux GUI terminals        1. /etc/ksh.kshrc (if compiled in)   1. /etc/bash.bashrc (distro-dependent)
#                         (GNOME Terminal, Alacritty,     2. $ENV (~/.kshrc)                   2. ~/.bashrc (Skips ~/.profile)
#                         etc.)                              Skips ~/.profile)
#                       • Typing ksh or bash inside
#                         an existing shell
#                       • tmux / screen
#
# Non-Interactive       • Running a script (./script.sh)  • ksh93: Reads nothing               • Reads $BASH_ENV (if set)
#                       • ssh host 'command'              • ksh88: Reads $ENV
# ===================== ================================= ==================================== ==============================================================
#
# The Z shell (zsh) does not use ~/.profile, it uses ~/.zprofile instead.
#
#
# Dependencies
# ------------
#
# - readlink

# ----------------------------------------------------------------------------
# 1 - Set USRHOME_DIR and USRHOME_DIR_USRCFG
# ------------------------------------------
#
# Identify the path of the usrcfg directory by taking advantage that usrhome
# and usrcfg are located inside the same parent directory, and that this
# script is executed via a symbolic link.
#
# If it has already been done, as indicated by the existence of the
# USRHOME_DIR environment variable, then skip this part.
#
# The setup script links ~/.profile directly to an absolute
# usrhome/dot/profile.sh (this file!). usrcfg is a sibling of usrhome.
#
# Note:  readlink is specified by POSIX.1-2024, but not POSIX.1-2017
#        If it is missing in your system please install it.
if [ -z "${USRHOME_DIR-}" ]; then
    if ! command -v readlink >/dev/null 2>&1; then
        printf '%s\n' 'USRHOME: readlink is required to resolve ~/.profile.' >&2
        return 1
    fi
    if ! usrhome_profile=$(readlink "$HOME/.profile"); then
        printf '%s\n' '*** ERROR: USRHOME: cannot read the ~/.profile symlink.' >&2
        return 1
    fi
    case $usrhome_profile in
        /*/dot/profile.sh) ;;
        *)
            printf '%s\n' '*** ERROR: USRHOME: ~/.profile must link to an absolute usrhome/dot/profile.sh path.' >&2
            return 1
            ;;
    esac
    USRHOME_DIR=${usrhome_profile%/dot/profile.sh}
    USRHOME_DIR_USRCFG=${USRHOME_DIR%/*}/usrcfg
    export USRHOME_DIR USRHOME_DIR_USRCFG
    unset usrhome_profile
fi

# ----------------------------------------------------------------------------
# 2 - Check if shell is interactive
# ---------------------------------
case "$-" in
    *i*)
        SHELL_IS_INTERACTIVE=true
        ;;
    *)
        SHELL_IS_INTERACTIVE=false
        ;;
esac

# Enable printing for a visible interactive session.
# Non-interactive descendants retain any inherited policy.
case $- in
    *i*)
        if [ -t 0 ] || [ -t 1 ] || [ -t 2 ]; then
            USRHOME_PRINT_ENABLED=1
            export USRHOME_PRINT_ENABLED
        fi
        ;;
esac

# ----------------------------------------------------------------------------
# 3 - Detect Shell
# ----------------
#
# Set USRHOME_SHELL and usrhome__running_shell
#
# shellcheck source=../ibin/which-shell
. "$USRHOME_DIR/ibin/which-shell"

# ----------------------------------------------------------------------------
# 3 - Execute Shell Startup File(s) for the Shell
# -----------------------------------------------
#
# This file is used by all POSIX shells supported by USRHOME except Bash and
# Zsh, which both have their own configurations and should never execute this
# file.  It uses a case statement which does the following:
#
# - Print an error if invoked for Bash and Zsh, and return 1.
# - Do nothing for sh and return 0
# - Print and error for tcsh and csh (which are not POSIX shells) and return 1.
#   Neither tcsh and csh are sourcing ~/.profile so they should never run this code.
#
# - For all other shells (which are all POSIX compliant at various levels):
#   - set the USRHOME_POSIX_EXTENSION_LEVEL environment variable identifying
#     the POSIX feature set they support.  User scripts can use this to determine
#     whether a script should be executed or not (since not all scripts on the internet
#     used to setup environments support strict POSIX).
#     See the file $USRHOME_DIR/doc/posix-shell-types.rst.txt for the list of extension
#     of each shell.
#
# Because the case statement is essentially a if/else chain, the code places
# the cases most likely used before the others.
#

case "$USRHOME_SHELL" in
    ksh*|pdksh)
        # Use the same value as used in $USRHOME_DIR/dot/kshrc.ksh
        USRHOME_POSIX_EXTENSION_LEVEL=4
        export USRHOME_POSIX_EXTENSION_LEVEL

        # Ensure that the ~/.kshrc file is executed for all Korn shell types
        # even legacy ones that only execute the file identified by the ENV
        # environment variable.
        # Also required for pdksh (on OpenBSD/NetBSD) to load ~/.kshrc at all.
        ENV="${HOME}/.kshrc"
        export ENV
        ;;

    mksh)
        USRHOME_POSIX_EXTENSION_LEVEL=4
        export USRHOME_POSIX_EXTENSION_LEVEL
        # - mksh login shell only process /etc/profile, nothing else.
        # - mksh non-login interactive executes "$ENV" and fallsback to
        #   ~/.mkshrc
        # Therefore set ENV in all cases and source ~/.kshrc when in login
        # to provide the same USRHOME user experience in login shells.
        # Required for mksh (on Linux/Android)
        #
        ENV="${HOME}/.kshrc"
        export ENV
        # shellcheck source=./kshrc.ksh
        . "$USRHOME_DIR/dot/kshrc.ksh"
        ;;

    # Busybox ash: strict POSIX core. with practical lightweight additions for embedded/BSD systems.
    ash)
        USRHOME_POSIX_EXTENSION_LEVEL=3
        export USRHOME_POSIX_EXTENSION_LEVEL
        # shellcheck source=../ibin/envfor-posix-shell
        . "$USRHOME_DIR/ibin/envfor-posix-shell"
        ;;

    # yash : 100% POSIX-compliant (including POSIX.1-2024 compliance in --posix mode),
    #        paired with a modern interactive engine.
    yash)
        USRHOME_POSIX_EXTENSION_LEVEL=2
        export USRHOME_POSIX_EXTENSION_LEVEL
        # shellcheck source=../ibin/envfor-posix-shell
        . "$USRHOME_DIR/ibin/envfor-posix-shell"
        ;;

    # dash: ultra-strict & minimal.  Implements POSIX plus a tiny set of Debian Policy
    #       requirement for maximum execution speed.
    #       Does not support source, [[ ]] for example.
    dash)
        USRHOME_POSIX_EXTENSION_LEVEL=1
        export USRHOME_POSIX_EXTENSION_LEVEL
        # shellcheck source=../ibin/envfor-posix-shell
        . "$USRHOME_DIR/ibin/envfor-posix-shell"
        ;;

    # post - strictest: strips out almost all non-POSIX extensions, even local and echo -n,
    #                   to test scripts against bare POSIX standards.
    posh)
        USRHOME_POSIX_EXTENSION_LEVEL=0
        export USRHOME_POSIX_EXTENSION_LEVEL
        # shellcheck source=../ibin/envfor-posix-shell
        . "$USRHOME_DIR/ibin/envfor-posix-shell"
        ;;

    # Bourne shell, but on many systems it's a wrapper.
    # USRHOME leaves this alone, to prevent interfering with systems operations.
    # - On macOS, /bin/sh is a thin C program that runs Bash 3.2 in strict POSIX mode
    #   and does not source any file, so this code is never executed.
    #   However, sh -l executes the login shell and then it sources /etc/profile
    #   and ~/.profile (which under USRHOME is a symlink to this file) and then this
    #   code executes: it prevents further execution to leave the shell intact and prevent
    #   injecting unexpected behaviour.
    sh)
        return 0
        ;;

    bash|zsh)
        printf -- "USRHOME ERROR: %s shell should not execute dot/profile.sh\n" "$USRHOME_SHELL"
        return 1
        ;;

    tcsh|csh)
        printf -- "USRHOME ERROR: %s shell is not supported: it's not a POSIX shell!\n" "$USRHOME_SHELL"
        return 1
        ;;

    *)
        printf -- "USRHOME ERROR: %s shell not supported!\n" "$USRHOME_SHELL"
        return 1
        ;;
esac

# ----------------------------------------------------------------------------
# 5 - Trace Shell Configuration if required
# -----------------------------------------
#
# This script needs to source user configuration scripts to
# figure out whether tracing is allowed, it sourced other files
# that reported nested tracing.  The level must be reset to 1.
if [ -n "$USRHOME_TRACE_LEVEL" ]; then
    unset USRHOME_TRACE_LEVEL
fi
# shellcheck disable=SC2088
usrhome_trace_in "~/.profile   --> \$USRHOME_DIR/dot/profile.sh"

# ----------------------------------------------------------------------------
# 6 - User-Specific Logic
# -----------------------
#
# [:todo 2024-05-01, by Pierre Rouleau:  Add ability to source usrcfg file if it exists.
#   The name of that file would probably be usrcfg/do-user-profile.sh
#   When adding it, the diagram must also be updated.
# ]

# ----------------------------------------------------------------------------
# Cleanup
usrhome_trace_out
# ----------------------------------------------------------------------------
# Local Variables:
# sh-shell: sh
# End:
