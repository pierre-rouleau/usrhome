# SH FILE: yashrc.sh
# shellcheck shell=sh
#
# Purpose   : USRHOME interactive startup file for Yash (~/.shrc)
# Created   : Wednesday, December  2 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-02 11:05:38 EST, updated by Pierre Rouleau>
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

# Guard against double-sourcing within the *same* shell process.
# NOTE: Do NOT export this variable! Exporting it would prevent interactive
# sub-shells (e.g., running `yash` inside `yash` or Emacs shell) from setting
# up aliases, functions, and prompts, which are not inherited across processes.
if [ -n "${USRHOME__YASHRC_SOURCED:-}" ]; then
    return 0
fi
USRHOME__YASHRC_SOURCED=1

# 1. Ensure USRHOME_DIR and USRHOME_DIR_USRCFG are resolved (in case this is
#    a non-login shell started from another environment).
if [ -z "${USRHOME_DIR:-}" ]; then
    if [ -d "$HOME/usrhome" ]; then
        export USRHOME_DIR="$HOME/usrhome"
    fi
fi

if [ -z "${USRHOME_DIR_USRCFG:-}" ]; then
    export USRHOME_DIR_USRCFG="$HOME/usrcfg"
fi

# 2. If not launched from a login shell, load setfor-all-config.sh so
#    USRHOME variables (e.g., USRHOME_USE_HOMEBREW, USRHOME_PROMPT_MODEL) exist.
if [ -z "${USRHOME__IN_LOGIN:-}" ]; then
    if [ -r "$USRHOME_DIR_USRCFG/setfor-all-config.sh" ]; then
        # shellcheck disable=SC1091 # Do not depend on presence of user file.
        . "$USRHOME_DIR_USRCFG/setfor-all-config.sh"
    fi
fi

# 3. Identify shell as yash for USRHOME utilities
USRHOME_SHELL="yash"
export USRHOME_SHELL
# yash : 100% POSIX-compliant (including POSIX.1-2024 compliance in --posix mode),
#        paired with a modern interactive engine.
USRHOME_POSIX_EXTENSION_LEVEL=2
export USRHOME_POSIX_EXTENSION_LEVEL

# 4. Configure PATH (runs once per shell; USRHOME's setfor-path sanitizes duplicates)
if [ -r "$USRHOME_DIR/ibin/setfor-path" ]; then
    # shellcheck source=../ibin/setfor-path
    . "$USRHOME_DIR/ibin/setfor-path"
fi

# # 5. Load  common USRHOME aliases/functions
if [ -r "$USRHOME_DIR/ibin/setfor-alias" ]; then
    # shellcheck source=../ibin/setfor-alias
    . "$USRHOME_DIR/ibin/setfor-alias"
fi

# 6. Load user-specific interactive configuration
if [ -r "$USRHOME_DIR_USRCFG/do-user-yashrc.sh" ]; then
    # shellcheck disable=SC1091 # Do not depend on presence of user file.
    . "$USRHOME_DIR_USRCFG/do-user-yashrc.sh"
fi

if [ -r "$USRHOME_DIR_USRCFG/do-user.sh" ]; then
    # shellcheck disable=SC1091 # Do not depend on presence of user file.
    . "$USRHOME_DIR_USRCFG/do-user.sh"
fi

# 7. Initialize prompt model (if defined in setfor-all-config.sh)
if [ -n "${USRHOME_PROMPT_MODEL:-}" ] && [ -r "$USRHOME_DIR/ibin/setfor-yash-prompt" ]; then
    # shellcheck source=../ibin/setfor-yash-prompt
    . "$USRHOME_DIR/ibin/setfor-yash-prompt"
fi

# ----------------------------------------------------------------------------
# Local Variables:
# sh-shell: sh
# End:
