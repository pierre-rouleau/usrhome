# ZSH Configuration FILE: zshrc
# shellcheck shell=sh
#
# Purpose   : Z Shell Recource Configuration - Define alias, functions, prompt.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Copyright (C) 2024-2026 by Pierre Rouleau
# Created   : Monday, March 18 2024.
# Time-stamp: <2026-12-08 17:04:08 EST, updated by Pierre Rouleau>
#
# ----------------------------------------------------------------------------
# Module Description
# ------------------
#
# To use it, create a ~/.zshrc symbolic link to this file.

# User's Z Shell RC : ~/.zshrc
# Executed at: login, new interactive shell
# Note: This is sourced: - when a terminal starts a new Z Shell
#                        - when a zsh sub-shell is started (manually or
#                          from an application)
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
#
# Not necessary for .zshrc because in all cases, the Z shell sources zshenv.zsh
# first and sources this file only when the shell is interactive.

# ----------------------------------------------------------------------------
# 3 - Set USRHOME_DIR and USRHOME_DIR_USRCFG
# ------------------------------------------
#
# As noted above the Z shell always sources the zshenv.zsh before sourcing this
# file: therefore USRHOME_DIR should always be already defined.  If this is not
# the case the shell does not behave as expected!  Report and stop!

if [ -z "$USRHOME_DIR" ]; then
    printf "USRHOME_DIR environment variable is not set in dot/zshrc.zsh!\n" >&2
    printf "\t Check your usrcfg files and activate tracing!\n" >&2
    return 1
fi

USRHOME_POSIX_EXTENSION_LEVEL=11
export USRHOME_POSIX_EXTENSION_LEVEL

# ----------------------------------------------------------------------------
# 4 - Determine User Shell Configuration and possibly trace this file
# -------------------------------------------------------------------
#
# Not necessary for .zshrc because in all cases, the Z shell sources zshenv.zsh
# first and does the work, and then source this file.

# shellcheck disable=SC2088 # Do not expand tilde in output
usrhome_trace_in "~/.zshrc    --> \$USRHOME_DIR/dot/zshrc.zsh"

# ----------------------------------------------------------------------------
# 5 - Set shortcut aliases and short functions for Z shell
# --------------------------------------------------------
#
# shellcheck source=../ibin/setfor-zsh-alias
. "$USRHOME_DIR/ibin/setfor-zsh-alias"
# The above also sources ibin/setfor-alias which defines _usrhome_sanitize_path

# ----------------------------------------------------------------------------
# 6 - Update Path in sub-shells if not already done
# -------------------------------------------------
#
# shellcheck source=../ibin/setfor-path
. "$USRHOME_DIR/ibin/setfor-path"

# ----------------------------------------------------------------------------
# 6.1 - Sanitize PATH
# -------------------
#
# Attempt to sanitize PATH.  On failure it will print a warning .
# If that occurs, continue configuring the shell.
_usrhome_sanitize_path || :


# ----------------------------------------------------------------------------
# 7 - Set Prompt control
# ----------------------
#
#shellcheck disable=SC1091 # Do not parse a Z shell specific file.
. "$USRHOME_DIR/ibin/setfor-zsh-prompt"

# ----------------------------------------------------------------------------
# 8 - Define set_title() and ssh4__remote()
# ------------------------------------------
# shellcheck source=../ibin/setfor-zsh-common
. "$USRHOME_DIR/ibin/setfor-zsh-common"

# Activate dynamic tracking title.
# Use a empty default Title Text.
# Inside a GNU screen we'll see the GNU screen session title if there's one.
set_title ""

# ----------------------------------------------------------------------------
# 9 - emacs-eat integration
# -------------------------

#shellcheck disable=SC3060 # Using zsh syntax, not supported by shellcheck
if [ "${INSIDE_EMACS/*,/}" = "eat" ] && [ -n "$EAT_SHELL_INTEGRATION_DIR" ]; then
    if [ -d "$EAT_SHELL_INTEGRATION_DIR" ] && [ -f "$EAT_SHELL_INTEGRATION_DIR/zsh" ]; then
        case "$-" in
            *i*)
                # interactive shell
                printf -- ".  Activating emacs-eat integration.\n"
                # shellcheck disable=SC1091
                . "$EAT_SHELL_INTEGRATION_DIR/zsh"
                ;;

            *)
                # non-interactive shell
                ;;
        esac
    fi
fi

# ----------------------------------------------------------------------------
# Initialize Zsh help on first use
# --------------------------------
#
unalias help 2>/dev/null || :

help() {
    builtin . "$USRHOME_DIR/dot/xtra/zsh-help-init.sh" || return 1
    \usrhome_help_init "$@"
}

# ----------------------------------------------------------------------------
# Source User Extra zshrc if it exists
# ------------------------------------
#
# This is done last.  Allowing user's code to overwrite variables and
# functions defined by USRHOME logic.
#
# source #3 (shown in diagram: zsh-bash-startup-01.png)
#           - Note: this will set the prompt if prompt model identified in
#                   USRHOME_PROMPT_MODEL_REQUIRES_RESTART is set to 0.
#
user_zshrc="$USRHOME_DIR_USRCFG/do-user-zshrc.zsh"
if [ -e "$user_zshrc" ]; then
    #shellcheck disable=SC1090 # Do not attempt to parse user file.
    . "$user_zshrc"
else
    # shellcheck source=../ibin/xtra/print-utilities.sh
    . "$USRHOME_DIR/ibin/xtra/print-utilities.sh"
    usrhome_printf_error "Cannot find the user's Z shell configuration file!
\t Expected file: %s
\t Please write it, use the template example as basis.
\t The template is: %s
" "$user_zshrc" "$USRHOME_DIR/template/usrcfg/do-user-zshrc.zsh"
fi
unset user_zshrc
# ----------------------------------------------------------------------------
# Cleanup
usrhome_trace_out
# ----------------------------------------------------------------------------
# Local Variables:
# sh-shell: zsh
# End:
