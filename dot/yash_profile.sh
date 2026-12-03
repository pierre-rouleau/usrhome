# SH FILE: yash_profile.sh
# shellcheck shell=sh
#
# Purpose   : USRHOME ~/.yash_profile: login startup for the yash shell.
# Created   : Wednesday, December  2 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-12-02 11:09:36 EST, updated by Pierre Rouleau>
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

# Guard against double-sourcing within the same shell process
if [ -n "${USRHOME__YASH_PROFILE_SOURCED:-}" ]; then
    return 0
fi
USRHOME__YASH_PROFILE_SOURCED=1

# yash : 100% POSIX-compliant (including POSIX.1-2024 compliance in --posix mode),
#        paired with a modern interactive engine.
USRHOME_POSIX_EXTENSION_LEVEL=2
export USRHOME_POSIX_EXTENSION_LEVEL

# 1. Optionally load /etc/profile (Yash does not read it automatically;
#    needed on systems like macOS where /usr/libexec/path_helper runs there).
if [ -r /etc/profile ] && [ -z "${USRHOME__ETC_PROFILE_SOURCED:-}" ]; then
    USRHOME__ETC_PROFILE_SOURCED=1
    . /etc/profile
fi

# 2. Mark that we are inside a login shell (unexported, matching USRHOME convention)
# shellcheck disable=SC2034 # [:todo 2026-12-02, by Pierre Rouleau: Get rid of USRHOME__IN_LOGIN??]
USRHOME__IN_LOGIN=1

# 3. Resolve USRHOME_DIR if not already set (fallback to ~/usrhome)
if [ -z "${USRHOME_DIR:-}" ]; then
    if [ -d "$HOME/usrhome" ]; then
        export USRHOME_DIR="$HOME/usrhome"
    fi
fi

if [ -z "${USRHOME_DIR_USRCFG:-}" ]; then
    export USRHOME_DIR_USRCFG="$HOME/usrcfg"
fi

# 4. Load core USRHOME user settings (sets USRHOME_USE_HOMEBREW, prompt model, etc.)
if [ -r "$USRHOME_DIR_USRCFG/setfor-all-config.sh" ]; then
    # shellcheck disable=SC1091 # Do not depend on presence of user file.
    . "$USRHOME_DIR_USRCFG/setfor-all-config.sh"
fi

# 5. Load Yash-specific login user configuration if present
if [ -r "$USRHOME_DIR_USRCFG/do-user-yash_profile.yash" ]; then
    # shellcheck disable=SC1091 # Do not depend on presence of user file.
    . "$USRHOME_DIR_USRCFG/do-user-yash_profile.yash"
fi

# ----------------------------------------------------------------------------
# Local Variables:
# sh-shell: sh
# End:
