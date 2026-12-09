# SH FILE: yash_profile.sh
# shellcheck shell=sh
#
# Purpose   : USRHOME ~/.yash_profile: login startup for the yash shell.
# Created   : Wednesday, December  2 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-09 13:44:26 EST, updated by Pierre Rouleau>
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

# 1 - Prevent multiple sourcing of this file in the current process
# -----------------------------------------------------------------
#
# Guard against double-sourcing within the *same* shell process.
if [ -n "${USRHOME__YASH_PROFILE_SOURCED:-}" ]; then
    return 0
fi
USRHOME__YASH_PROFILE_SOURCED=1

# Start timing interactive login configuration.
case $- in
    *i*)
        # Discard any timestamp inherited from another shell.
        unset _uh_yash_start _uh_yash_start_owner
        _uh_yash_start_owner=$$
        if _uh_yash_start=$(date +%s 2>/dev/null); then
            case $_uh_yash_start in
                ''|*[!0-9]*) _uh_yash_start= ;;
            esac
        else
            _uh_yash_start=
        fi
        ;;
esac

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
# The setup script links ~/.yash_profile directly to an absolute
# usrhome/dot/yash_profile.sh (this file!). usrcfg is a sibling of usrhome.
#
# Note:  readlink is specified by POSIX.1-2024, but not POSIX.1-2017
#        If it is missing in your system please install it.
if [ -z "${USRHOME_DIR-}" ]; then
    if ! command -v readlink >/dev/null 2>&1; then
        printf '%s\n' 'USRHOME: readlink is required to resolve ~/.profile.' >&2
        unset USRHOME__YASH_PROFILE_SOURCED
        return 1
    fi
    if ! _uh_yash_profile=$(readlink "$HOME/.yash_profile"); then
        printf '%s\n' '*** ERROR: USRHOME: cannot read the expected ~/.yash_profile symlink.' >&2
        unset USRHOME__YASH_PROFILE_SOURCED
        return 1
    fi
    case $_uh_yash_profile in
        /*/dot/yash_profile.sh) ;;
        *)
            printf '%s\n' '*** ERROR: USRHOME: ~/.yash_profile must link to an absolute usrhome/dot/yash_profile.sh path.' >&2
            unset USRHOME__YASH_PROFILE_SOURCED
            return 1
            ;;
    esac
    USRHOME_DIR=${_uh_yash_profile%/dot/yash_profile.sh}
    USRHOME_DIR_USRCFG=${USRHOME_DIR%/*}/usrcfg
    export USRHOME_DIR USRHOME_DIR_USRCFG
    unset _uh_yash_profile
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
# 4 - Check if shell is interactive
# ---------------------------------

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

#[:todo 2026-12-03, by Pierre Rouleau: the following cause a crash inside macOS /etc/profile - Fix that??]
# # 1. Optionally load /etc/profile (Yash does not read it automatically;
# #    needed on systems like macOS where /usr/libexec/path_helper runs there).
# if [ -r /etc/profile ] && [ -z "${USRHOME__ETC_PROFILE_SOURCED:-}" ]; then
#     USRHOME__ETC_PROFILE_SOURCED=1
#     . /etc/profile
# fi

# ----------------------------------------------------------------------------
# 4.1 Mark that we are inside a login shell (unexported, matching USRHOME convention)
# -----------------------------------------
# shellcheck disable=SC2034 # [:todo 2026-12-02, by Pierre Rouleau: Get rid of USRHOME__IN_LOGIN??]
USRHOME__IN_LOGIN=1


# ----------------------------------------------------------------------------
# 6 - Determine User Shell Configuration
# --------------------------------------
#
# shellcheck disable=SC2088 # Don't expand ~
_USRHOME_BEFORE_SETFOR_ALL_CONFIG="~/.yash_profile   --> \$USRHOME_DIR/dot/yash_profile.sh"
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
# Leave _usrhome_config defined for $USRHOME_DIR/dot/yashrc.sh

# ----------------------------------------------------------------------------
# 7  - Define USRHOME printing functions
# -------------------------------------
#
# shellcheck source=../ibin/xtra/print-utilities.sh
. "$USRHOME_DIR/ibin/xtra/print-utilities.sh"

# ----------------------------------------------------------------------------
# 8 - Configure PATH if the user enabled login configuration.
# -----------------------------------------------------------
#
if [ "${USRHOME_CONFIG_AT_LOGIN-}" = 1 ]; then
    # shellcheck source=../ibin/setfor-path
    . "$USRHOME_DIR/ibin/setfor-path"
fi

# ----------------------------------------------------------------------------
# 9 - Load Yash-specific login user configuration if present
# ----------------------------------------------------------
#
if [ -r "$USRHOME_DIR_USRCFG/do-user-yash_profile.yash" ]; then
    # shellcheck disable=SC1091 # Do not depend on presence of user file.
    . "$USRHOME_DIR_USRCFG/do-user-yash_profile.yash"
fi

# ----------------------------------------------------------------------------
# Cleanup

usrhome_trace_out
unset USRHOME__IN_LOGIN
# ----------------------------------------------------------------------------
# Local Variables:
# sh-shell: sh
# End:
