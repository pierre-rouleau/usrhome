# Bash Configuration FILE: bash_logout.bash
# shellcheck shell=bash
#
# Purpose   : Bash ~/.bash_logout Configuration File - Sourced in interactive logout shell.
# Created   : Sunday, April  7 2024.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-08 08:28:20 EST, updated by Pierre Rouleau>
# ----------------------------------------------------------------------------
# Module Description
# ------------------
#
# Optional Bash Logout, used by creating a ~/.bash_logout symlink to this file.
#
# The content of this file should support several Linux distributions.
# It also supports macOS.
#
# If this content does NOT corresponds to what you need, leave the ~/.bash_logout
# untouched or create a symnlink to you files stored inside the usrcfg directory.

# ----------------------------------------------------------------------------
# Code
# ----
#
#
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
if [[ -z $USRHOME_DIR ]]; then
    # - Identify the name of what bash executed (that should be the ~/.bashrc symlink)
    script=${BASH_SOURCE[0]}
    # - Then identify the real file pointed by that symlink: it should be
    #   this file,the usrhome/dot/bashrc.bash, with the complete path.
    original_script="$(readlink "$script")"
    # Then identify the parent directory of the file, that's the parent
    # of the usrcfg directory too.
    usrhome_parent="$(dirname "$(dirname "$(dirname "$original_script")")")"
    export USRHOME_DIR="$usrhome_parent/usrhome"
    export USRHOME_DIR_USRCFG="$usrhome_parent/usrcfg"
fi

# 2 - Determine User Shell Configuration
# --------------------------------------
#
# shellcheck disable=SC2088 # Don't expand ~
_USRHOME_BEFORE_SETFOR_ALL_CONFIG="~/.bash_logout  --> \$USRHOME_DIR/dot/bash_logout.bash"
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

case $(uname) in
    'Darwin' )
        ;;

    'Linux' )
        # when leaving the console clear the screen to increase privacy
        if [ "$SHLVL" = 1 ]; then
            [ -x /usr/bin/clear_console ] && /usr/bin/clear_console -q
        fi
        ;;
esac

# ----------------------------------------------------------------------------
# Cleanup
usrhome_trace_out
# ----------------------------------------------------------------------------
# Local Variables:
# sh-shell: bash
# End:
