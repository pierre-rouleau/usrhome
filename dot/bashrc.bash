# Bash Configuration FILE: bashrc.bash
# shellcheck shell=bash
#
# Purpose   : ~/.bashrc Bash Configuration File - Always sourced.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Copyright (C) 2024, 2026 by Pierre Rouleau
# Created   : Monday, April  8 2024.
# Time-stamp: <2026-12-08 17:04:10 EST, updated by Pierre Rouleau>
#
# ----------------------------------------------------------------------------
# Module Description
# ------------------
#
# Entry point for the USRHOME control of the Bash shell.
#
# To use it, create a ~/.bashrc symbolic link to this file.
#
# - If not already done, sets the important USRHOME environment variables:
#   - USRHOME_DIR
#   - USRHOME_DIR_USRCFG
#
# - Determines if shell tracing is activated by sourcing user's controlled
#   file: usrcfg/setfor-all-config.sh
#
#   - When tracing is required, that file must also define the USRHOME shell
#     tracing functions by sourcing file: usrhome/ibin/shell-tracing.sh
#
# - If required print tracing of this file.
#
# ----------------------------------------------------------------------------
# Code
# ----

# 1: Emacs Tramp Guard
# --------------------
#
# To allow Emacs to access this host remotely, simplify the shell startup
# to the extreme.  Tramp sets TERM to dumb (but Emacs shell also).
# - When TERM is dumb and the process is not already running under Emacs
#   set the prompt to a short string and skip all shell configuration.
#
if [ "$TERM" = "dumb" ] && [ -z "$INSIDE_EMACS" ] ; then
    PS1='$ '
    export PS1
    PROMPT='$ '
    export PROMPT
    return
fi

# ----------------------------------------------------------------------------
# 2 - Set printing capability
# ---------------------------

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
# 3 - Set USRHOME_DIR and USRHOME_DIR_USRCFG
# ------------------------------------------
#
# Identify the path of the usrcfg directory by taking advantage that usrhome
# and usrcfg are located inside the same parent directory, and that this
# script is executed via a symbolic link.
#
# If it has already been done, as indicated by the existence of the
# USRHOME_DIR environment variable, then skip this part.
#
if [ -z "${USRHOME_DIR-}" ]; then
    # - Identify the name of what bash executed (that should be the ~/.bashrc symlink)
    script=${BASH_SOURCE[0]}
    # - Then identify the real file pointed by that symlink: it should be
    #   this file,the usrhome/dot/bashrc.bash, with the complete path.
    if ! original_script="$(readlink "$script")"; then
        printf '*** ERROR USRHOME: cannot read the .bash_profile link: %s\n' "$script" >&2
        return 1
    fi

    # Anchor a relative target to the directory containing the symlink.
    case $original_script in
        # absolute symlink target; keep unchanged.
        /*)
        ;;

        # relative symlink target: use an absolute path in envvar
        *)
            case $script in
                */*) script_dir=${script%/*}
                     [ -n "$script_dir" ] || script_dir=/ ;;
                *)   script_dir=. ;;
            esac
            if ! script_dir=$(CDPATH='' cd -P -- "$script_dir" && pwd -P); then
                printf '*** ERROR USRHOME: cannot resolve the zshenv link directory: %s\n' "$script" >&2
                return 1
            fi
            original_script=$script_dir/$original_script
            ;;
    esac

    # Then identify the parent directory of the file, that's the parent
    # of the usrcfg directory too.
        # - Then identify the parent directory of the file, that's the parent
    #   of the usrcfg directory too.
    usrhome_parent=${original_script%/}   # Remove any trailing slash first
    usrhome_parent=${usrhome_parent%/*}   # 1st dirname
    usrhome_parent=${usrhome_parent%/*}   # 2nd dirname
    usrhome_parent=${usrhome_parent%/*}   # 3rd dirname
    export USRHOME_DIR="$usrhome_parent/usrhome"
    export USRHOME_DIR_USRCFG="$usrhome_parent/usrcfg"
fi

USRHOME_POSIX_EXTENSION_LEVEL=10
export USRHOME_POSIX_EXTENSION_LEVEL

# ----------------------------------------------------------------------------
# 4 - Determine User Shell Configuration and possibly trace this file
# -------------------------------------------------------------------
#
# shellcheck disable=SC2088 # Don't expand ~
_USRHOME_BEFORE_SETFOR_ALL_CONFIG="~/.bashrc    --> \$USRHOME_DIR/dot/bashrc.bash"
usrhome_config="$USRHOME_DIR_USRCFG/setfor-all-config.sh"
if [ -e "$usrhome_config" ]; then
    # shellcheck disable=SC1090
    . "$usrhome_config"
else
    # shellcheck source=../ibin/xtra/print-utilities.sh
    . "$USRHOME_DIR/ibin/xtra/print-utilities.sh"
    usrhome_printf_error "Cannot find the user's configuration file!
\t Expected file: %s
\t Please write it, use the template example as basis.
\t The template is: %s
" "$usrhome_config" "$USRHOME_DIR/template/usrcfg/setfor-all-config.sh"

    # When usrcfg is not defined, disable any tracing by defining dummy functions.
    usrhome_trace_in() {
        :
    }
    usrhome_trace_out() {
        :
    }
fi
unset usrhome_config

# ----------------------------------------------------------------------------
# 4 - Source Bash Global Definitions
# ----------------------------------
if [ -f /etc/bashrc ] && [ -r /etc/bashrc ]; then
    usrhome_trace_in "/etc/bashrc"
    # shellcheck disable=SC1091 # don't try following that file.
    . /etc/bashrc
    usrhome_trace_out
fi

# ----------------------------------------------------------------------------
# 5 - Set shortcut aliases and short functions for Bash shell
# -----------------------------------------------------------
#
# shellcheck source=../ibin/setfor-bash-alias
. "$USRHOME_DIR/ibin/setfor-bash-alias"
# The above also sources ibin/setfor-alias which defines _usrhome_sanitize_path.

# ----------------------------------------------------------------------------
# 6 - Update Path in sub-shells if not already done
# -------------------------------------------------

if [ -z "$USRHOME__IN_LOGIN" ] || [ "$USRHOME_CONFIG_AT_LOGIN" = "1" ]; then
    # Update the PATH when:
    # - NOT in login shell OR
    # - if explicitly requested by $USRHOME_DIR_USRCFG/setfor-all-config.sh file
    #   by setting USRHOME_CONFIG_AT_LOGIN to 1.

    # shellcheck disable=SC1091
    . "$USRHOME_DIR/ibin/setfor-path"

    # ----------------------------------------------------------------------------
    # 6.1 - Sanitize PATH
    # -------------------
    #
    # Attempt to sanitize PATH.  On failure it will print a warning .
    # If that occurs, continue configuring the shell.
    _usrhome_sanitize_path || :
fi

# ----------------------------------------------------------------------------
# 7 - Set Prompt control
# ----------------------
#
# shellcheck source=../ibin/setfor-bash-prompt
. "$USRHOME_DIR/ibin/setfor-bash-prompt"

# ----------------------------------------------------------------------------
# 8 - Define set_title() and ssh4__remote()
# ------------------------------------------
# shellcheck source=../ibin/setfor-bash-common
. "$USRHOME_DIR/ibin/setfor-bash-common"

# Activate dynamic tracking title as soon as Bash takes over.
# Use a empty default Title Text.
# Inside a GNU screen we'll see the GNU screen session title if there's one.
set_title ""

# ----------------------------------------------------------------------------
# 9 - emacs-eat integration
# ------------------------

if [ "${INSIDE_EMACS/*,/}" = "eat" ] && [ -n "$EAT_SHELL_INTEGRATION_DIR" ]; then
    if [ -d "$EAT_SHELL_INTEGRATION_DIR" ] && [ -f "$EAT_SHELL_INTEGRATION_DIR/bash" ]; then
        case "$-" in
            *i*)
                # interactive shell
                printf -- ".  Activating emacs-eat integration.\n"
                # shellcheck disable=SC1091
                . "$EAT_SHELL_INTEGRATION_DIR/bash"
                ;;

            *)
                # non-interactive shell
                ;;
        esac
    fi
fi

# ----------------------------------------------------------------------------
# Topic: Start ssh-agent if it is not already running
# ---------------------------------------------------

case "$(uname)" in
    Darwin|*BSD|DragonFly)
        # shellcheck disable=SC2009
        if ! ps aux | grep -v grep | grep ssh-agent  > /dev/null 2>&1; then
            eval "$(ssh-agent)"
        fi
        ;;

    Linux)
        # On Linux
        # shellcheck disable=SC2009
        if ! ps -ux | grep -v grep | grep ssh-agent  > /dev/null 2>&1; then
            eval "$(ssh-agent)"
        fi
        ;;
esac

# ----------------------------------------------------------------------------
# User Bash Specific Configuration
# --------------------------------

if [ -z "$USRHOME__IN_LOGIN" ] || [ "$USRHOME_CONFIG_AT_LOGIN" = "1" ]; then
    # ----------------------------------------------------------------------------
    # Source User Extra Bash Configuration if it exists
    # -------------------------------------------------
    # source #5 (shown in diagram)
    #
    # The user logic can override anything that was defined by the USRHOME logic.
    user_bashrc="$USRHOME_DIR_USRCFG/do-user-bashrc.bash"
    if [[ -f "$user_bashrc" ]]; then
        # shellcheck disable=SC1090
        . "$user_bashrc"
    fi
fi

# ----------------------------------------------------------------------------
# Cleanup
unset usrhome_parent
unset original_script
unset script_dir
unset script

usrhome_trace_out
# ----------------------------------------------------------------------------
# Local Variables:
# sh-shell: bash
# End:
