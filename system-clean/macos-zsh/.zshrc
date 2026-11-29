#!/bin/sh
# SH FILE: .zshrc
#
# Purpose   : System Clean macOS Z Shell startup.
# Created   : Saturday, November 28 2026.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Time-stamp: <2026-11-28 11:43:56 EST, updated by Pierre Rouleau>
# ----------------------------------------------------------------------------
# Module Description
# ------------------
#
# This implements a Z Shell that is similar to the factory-clean zsh shipped
# with macOS.
#
# Note: since the default implementation stores the files inside the USRHOME
#       Git repo, the script prevents zsh from writing the history inside
#       the directory, as identified by 'NO-HISTORY' tag below.
#
#       If you want to be able have this system shell maintain it's own history
#       then:
#       - copy all the files of this directory inside another directory
#       - remove all code located inside the 'NO-HISTORY' section
#       - and update the Terminal settings appropriately.

# ----------------------------------------------------------------------------
# Dependencies
# ------------
#
# macOS, zsh

# ----------------------------------------------------------------------------
# Code
# ----
#
#
export PATH="/usr/bin:/bin:/usr/sbin:/sbin"
bindkey -e

# NO-HISTORY:
# Prevent zsh and macOS Terminal from writing history or session files to ZDOTDIR
#
# Keep command history in memory during your active session (so Up-arrow
# still works), without writing a .zsh_history file to disk when you exit.

unset HISTFILE
export SAVEHIST=0
export SHELL_SESSIONS_DISABLE=1

# ----------------------------------------------------------------------------
