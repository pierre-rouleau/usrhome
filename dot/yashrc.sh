# SH FILE: yashrc.sh
# shellcheck shell=sh
#
# Purpose   : USRHOME interactive startup file for Yash (~/.shrc)
# Created   : Wednesday, December  2 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-09 14:04:30 EST, updated by Pierre Rouleau>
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

# 1 - Prevent multiple sourcing of this file
# ------------------------------------------
# Guard against double-sourcing within the *same* shell process.
# NOTE: Do NOT export this variable! Exporting it would prevent interactive
# sub-shells (e.g., running `yash` inside `yash` or Emacs shell) from setting
# up aliases, functions, and prompts, which are not inherited across processes.
if [ -n "${USRHOME__YASHRC_SOURCED:-}" ]; then
    return 0
fi
USRHOME__YASHRC_SOURCED=1

# Configure only visible interactive sessions for printing, but not in a dumb terminal nor inside Emacs
case $- in
    *i*)
        if [ "${TERM-}" = dumb ] && [ -z "${INSIDE_EMACS-}" ]; then
            PS1='$ '
            YASH_PS1='$ '
            unset _uh_yash_start _uh_yash_start_owner
            return 0
        fi
        if [ -t 0 ] || [ -t 1 ] || [ -t 2 ]; then
            USRHOME_PRINT_ENABLED=1
            export USRHOME_PRINT_ENABLED
        fi
        ;;
esac

# ----------------------------------------------------------------------------
# 1.1 - Update SHLVL
# ------------------

case ${SHLVL-} in
    ''|*[!0-9]*|0[0-9]*)
        SHLVL=1
        ;;
    *)
        if [ "$SHLVL" -lt 10000 ] 2>/dev/null; then
            SHLVL=$((SHLVL + 1))
        else
            SHLVL=1
        fi
        ;;
esac
export SHLVL

# ----------------------------------------------------------------------------
# 2 - Set USRHOME_DIR and USRHOME_DIR_USRCFG
# ------------------------------------------
#
# Identify the path of the usrcfg directory by taking advantage that usrhome
# and usrcfg are located inside the same parent directory, and that this
# script is executed via a symbolic link.
#
# If it has already been done, as indicated by the existence of the
# USRHOME_DIR environment variable, then skip this part.
#
# The setup script links ~/.yashrc directly to an absolute
# usrhome/dot/yashrc.sh (this file!). usrcfg is a sibling of usrhome.
#
# Note:  readlink is specified by POSIX.1-2024, but not POSIX.1-2017
#        If it is missing in your system please install it.
if [ -z "${USRHOME_DIR-}" ]; then
    if ! command -v readlink >/dev/null 2>&1; then
        printf '%s\n' 'USRHOME: readlink is required to resolve ~/.profile.' >&2
        unset USRHOME__YASHRC_SOURCED
        return 1
    fi
    if ! _uh_yashrc=$(readlink "$HOME/.yashrc"); then
        printf '%s\n' '*** ERROR: USRHOME: cannot read the expected ~/.yashrc symlink.' >&2
        unset USRHOME__YASHRC_SOURCED
        return 1
    fi
    case $_uh_yashrc in
        /*/dot/yashrc.sh) ;;
        *)
            printf '%s\n' '*** ERROR: USRHOME: ~/.yashrc must link to an absolute usrhome/dot/yashrc.sh path.' >&2
            unset USRHOME__YASHRC_SOURCED
            return 1
            ;;
    esac
    USRHOME_DIR=${_uh_yashrc%/dot/yashrc.sh}
    USRHOME_DIR_USRCFG=${USRHOME_DIR%/*}/usrcfg
    export USRHOME_DIR USRHOME_DIR_USRCFG
    unset _uh_yashrc
fi

# ----------------------------------------------------------------------------
# 3 - Identify Yash
# -----------------
#
# 3. Identify shell as yash for USRHOME utilities
USRHOME_SHELL="yash"
export USRHOME_SHELL

# yash : 100% POSIX-compliant (including POSIX.1-2024 compliance in --posix mode),
#        paired with a modern interactive engine.
USRHOME_POSIX_EXTENSION_LEVEL=2
export USRHOME_POSIX_EXTENSION_LEVEL

# ----------------------------------------------------------------------------
# 5 - Determine User Shell Configuration
# --------------------------------------
#
# Read user's configuration if it was not already done in $USRHOME_DIR/dot/yash_profile.sh

if [ -z "${_usrhome_config-}" ]; then
    # shellcheck disable=SC2088 # Don't expand ~
    _USRHOME_BEFORE_SETFOR_ALL_CONFIG="~/.yashrc   --> \$USRHOME_DIR/dot/yashrc.sh"
    _usrhome_config="$USRHOME_DIR_USRCFG/setfor-all-config.sh"
    if [ -r "$_usrhome_config" ]; then
        # shellcheck disable=SC1090
        . "$_usrhome_config"
    else
    # shellcheck source=../ibin/xtra/print-utilities.sh
    . "$USRHOME_DIR/ibin/xtra/print-utilities.sh"
    usrhome_printf_error "Cannot find the user's configuration file!
\t Expected file: %s
\t Please write it, use the template example as basis.
\t The template is: %s
" "$_usrhome_config" "$USRHOME_DIR/template/usrcfg/setfor-all-config.sh"

    # When usrcfg is not defined, disable any tracing by defining dummy functions.
    usrhome_trace_in() {
        :
    }
    usrhome_trace_out() {
        :
    }
    fi
fi
unset _usrhome_config

# ----------------------------------------------------------------------------
# 6 - Define USRHOME printing functions
# -------------------------------------
#
# shellcheck source=../ibin/xtra/print-utilities.sh
. "$USRHOME_DIR/ibin/xtra/print-utilities.sh"

# ----------------------------------------------------------------------------
# 7 - Configure PATH
# ------------------
#
# The interactive RC phase is no longer the login configuration phase.
case $- in
    *i*) unset USRHOME__IN_LOGIN ;;
esac

# shellcheck source=../ibin/setfor-path
. "$USRHOME_DIR/ibin/setfor-path"

# ----------------------------------------------------------------------------
# 8 - Set the alias, define usrhome_sanitize_path
# ------------------------------------------------

# shellcheck source=../ibin/setfor-alias
. "$USRHOME_DIR/ibin/setfor-alias"

# ----------------------------------------------------------------------------
# 9 - Load USRHOME standard user config if present
# ------------------------------------------------

if [ -r "$USRHOME_DIR_USRCFG/do-user.sh" ]; then
    # shellcheck disable=SC1091 # Do not depend on presence of user file.
    . "$USRHOME_DIR_USRCFG/do-user.sh"
fi

# ----------------------------------------------------------------------------
# 10 - Load yash user-specific interactive configuration if present
# -----------------------------------------------------------------

if [ -r "$USRHOME_DIR_USRCFG/do-user-yashrc.sh" ]; then
    # shellcheck disable=SC1091 # Do not depend on presence of user file.
    . "$USRHOME_DIR_USRCFG/do-user-yashrc.sh"
fi

# ----------------------------------------------------------------------------
# 11 - Define yash specific prompt logic if not already set
# ---------------------------------------------------------

if [ -n "${USRHOME_PROMPT_MODEL:-}" ] && [ -r "$USRHOME_DIR/ibin/setfor-yash-prompt" ]; then
    # shellcheck source=../ibin/setfor-yash-prompt
    . "$USRHOME_DIR/ibin/setfor-yash-prompt"
fi

# ----------------------------------------------------------------------------
# 12 - Sanitize PATH
# ------------------

if command -v usrhome_sanitize_path >/dev/null 2>&1; then
    usrhome_sanitize_path || :
fi

# ----------------------------------------------------------------------------
# Cleanup

usrhome_trace_out

# ----------------------------------------------------------------------------
# Local Variables:
# sh-shell: sh
# End:
