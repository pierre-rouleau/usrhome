# ZSH Configuration FILE: zshrc
# shellcheck shell=sh
#
# Purpose   : Z Shell Recource Configuration - Define alias, functions, prompt.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Copyright (C) 2024-2026 by Pierre Rouleau
# Created   : Monday, March 18 2024.
# Time-stamp: <2026-12-08 14:15:37 EST, updated by Pierre Rouleau>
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
# USRHOME-specific code
# ---------------------
USRHOME_POSIX_EXTENSION_LEVEL=11
export USRHOME_POSIX_EXTENSION_LEVEL

# Topic: Emacs Tramp support
# --------------------------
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


# Check Environment Consistency and Support Tracing
# -------------------------------------------------
#
if [ -z "$USRHOME_DIR" ]; then
    printf "USRHOME_DIR environment variables not available!\n" >&2
    printf "\t Check your usrcfg files!\n"                      >&2
fi

# shellcheck disable=SC2088 # Do not expand tilde in output
usrhome_trace_in "~/.zshrc    --> \$USRHOME_DIR/dot/zshrc.zsh"

# ----------------------------------------------------------------------------
# Set shortcut alias for Z shell
# ------------------------------
# source #1 (shown in diagram: zsh-bash-startup-01.png)
# shellcheck source=../ibin/setfor-zsh-alias
. "$USRHOME_DIR/ibin/setfor-zsh-alias"
# The above also sources ibin/setfor-alias which defines _usrhome_sanitize_path

# ----------------------------------------------------------------------------
# Update Path in sub-shells if not already done
# ---------------------------------------------
# source #2 (shown in diagram: zsh-bash-startup-01.png)
# shellcheck source=../ibin/setfor-path
. "$USRHOME_DIR/ibin/setfor-path"

# ----------------------------------------------------------------------------
# Sanitize PATH
# -------------
#
# Attempt to sanitize PATH.  On failure it will print a warning .
# If that occurs, continue configuring the shell.
_usrhome_sanitize_path || :

# ----------------------------------------------------------------------------
# Initialize Zsh help on first use
# --------------------------------
#
unalias help 2>/dev/null || :

help() {
    builtin . "$USRHOME_DIR/dot/xtra/zsh-help-init.sh" || return 1
    \usrhome_help_init "$@"
}

# ------------------------------------------
# Update prompt
# -------------
#
#shellcheck disable=SC1091 # Do not parse a Z shell specific file.
. "$USRHOME_DIR/ibin/setfor-zsh-prompt"

# ----------------------------------------------------------------------------
# Topic: emacs-eat integration
# ----------------------------

#shellcheck disable=SC3060 # Using zsh syntax, not supported by shellcheck
if [ "${INSIDE_EMACS/*,/}" = "eat" ] && [ -n "$EAT_SHELL_INTEGRATION_DIR" ]; then
    if [ -d "$EAT_SHELL_INTEGRATION_DIR" ]; then
        echo ".  Activating emacs-eat integration."
        #shellcheck disable=SC1091 # Do not attempt to parse 3rd party file.
        . "$EAT_SHELL_INTEGRATION_DIR/zsh"
    fi
fi

# Topic: Title
# ------------
# Define set_title() and ssh4__remote()
# shellcheck source=../ibin/setfor-zsh-common
. "$USRHOME_DIR/ibin/setfor-zsh-common"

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
