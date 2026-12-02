# Bash Configuration FILE: bashrc.bash
# shellcheck shell=bash
#
# Purpose   : ~/.bashrc Bash Configuration File - Always sourced.
# Author    : Pierre Rouleau <prouleau001@gmail.com>
# Copyright (C) 2024, 2026 by Pierre Rouleau
# Created   : Monday, April  8 2024.
# Time-stamp: <2026-12-01 21:16:06 EST, updated by Pierre Rouleau>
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
USRHOME_POSIX_EXTENSION_LEVEL=10
export USRHOME_POSIX_EXTENSION_LEVEL
#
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


# Topic: Startup: 1.0 - Source Global Definitions
# ---------------------------------------------
if [ -f /etc/bashrc ]; then
    # shellcheck disable=SC1091 # don't try following that file.
    . /etc/bashrc
fi

# Topic: Startup: 1.1 - Check if shell is interactive
# -------------------------------------------------
# Clear any inherited export attribute before setting the shell-local value.
unset SHELL_IS_INTERACTIVE
case "$-" in
    *i*)
        SHELL_IS_INTERACTIVE=true
        ;;
    *)
        SHELL_IS_INTERACTIVE=false
        ;;
esac

# Topic: Startup: 1.2 - Start ssh-agent if it is not already running
# ------------------------------------------------------------------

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


# Topic: Startup 2 - Set USRHOME_DIR and USRHOME_DIR_USRCFG
# ---------------------------------------------------------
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
# source #1 (shown in diagram: zsh-bash-startup-01.png)
usrhome_config="$USRHOME_DIR_USRCFG/setfor-all-config.sh"
if [ -e "$usrhome_config" ]; then
    # shellcheck disable=SC1090
    . "$usrhome_config"
else
    printf -- "\
***USRHOME WARNING!!*********************************************
Cannot find the user's configuration file!
 Expected file: %s
 Please write it, use the template example as basis.
 The template is: %s

 Proceeding without user-specific configuration.
  USRHOME specific commands and prompts are available
  with default settings.

 For more information, see
 https://github.com/pierre-rouleau/usrhome/blob/main/readme.rst#the-z-and-bash-shell-startup-dot-files-and-user-configuration

***************************************************************
" "$usrhome_config" "$USRHOME_DIR/template/usrcfg/setfor-all-config.sh"

    # When usrcfg is not defined, disable any tracing by defining dummy functions.
    usrhome_trace_in()
    {
        printf -- ""
    }

    usrhome_trace_out()
    {
        printf -- ""
    }
fi
unset usrhome_config

# 3 - Trace Shell Configuration if required
# -----------------------------------------
#
# This script needs to source user configuration scripts to
# figure out whether tracing is allowed, it sourced other files
# that reported nested tracing.  The level must be reset to 1.
if [ -n "$USRHOME_TRACE_LEVEL" ]; then
    unset USRHOME_TRACE_LEVEL
fi
# shellcheck disable=SC2088
usrhome_trace_in "~/.bashrc    --> \$USRHOME_DIR/dot/bashrc.bash"

# ----------------------------------------------------------------------------
# Set shortcut aliases and short functions for Bash shell
# -------------------------------------------------------

# source #2 (shown in diagram: zsh-bash-startup-01.png)
# shellcheck source=../ibin/setfor-bash-alias
. "$USRHOME_DIR/ibin/setfor-bash-alias"
# The above also sources ibin/setfor-alias which defines _usrhome_sanitize_path.

# ----------------------------------------------------------------------------
if [ -z "$USRHOME__IN_LOGIN" ] || [ "$USRHOME_CONFIG_AT_LOGIN" = "1" ]; then
    # Update the PATH when:
    # - NOT in login shell OR
    # - if explicitly requested by $USRHOME_DIR_USRCFG/setfor-all-config.sh file
    #   by setting USRHOME_CONFIG_AT_LOGIN to 1.

    # ----------------------------------------------------------------------------
    # Update Path in sub-shells if not already done
    # ---------------------------------------------
    # source #3 (shown in diagram: zsh-bash-startup-01.png)
    # shellcheck disable=SC1091
    . "$USRHOME_DIR/ibin/setfor-path"

    # ----------------------------------------------------------------------------
    # Sanitize PATH
    # -------------
    #
    # Attempt to sanitize PATH.  On failure it will print a warning .
    # If that occurs, continue configuring the shell.
    _usrhome_sanitize_path || :
fi

# ----------------------------------------------------------------------------
# Topic: Prompt control
# =====================
#
# There are several ways to compute elapsed time in Bash.
# - Using the SECOND variable: number of seconds since Bash started.
# - Using the GNU coreutil date to compute date in seconds with milliseconds resolution:
#    - on Linux:   `date +%s%3N`
#    - on macOS:  `gdate +%s%3N`
#

# Set variables that will be used later

timer_fct=none
case "$(uname)" in
    Darwin)
        if [ -n "$USRHOME_SLOW_TIMER" ]; then
            # On macOS, the fast timer using gdate may cause a race condition
            # during piped commands which will be reported on the shell by the
            # following (or similar) message:
            #
            #  bash: child setpgid (71244 to 71241): Operation not permitted
            #
            # To prevent that, either do not install gdate or set the
            # USRHOME_SLOW_TIMER environment variable, forcing the prompt
            # logic to use the 1-second resolution date command.
            timer_fct="macOS-date"

        else
            if gdate > /dev/null 2>&1; then
                # gdate is available
                timer_fct="gdate"
            else
                timer_fct="macOS-date"
            fi
        fi
        ;;

    Linux)
        timer_fct="date"
        ;;

    *)
        # By default use a resolution of 1 second
        timer_fct="macOS-date"
        ;;
esac

if [ "${timer_fct}" = "macOS-date" ]; then
    # No definition yet. Use functions with a resolution of 1 second.
    usrhome_start_timer()
    {
        usrhome_cmd_start_time=${usrhome_cmd_start_time:-$SECONDS}
    }

    usrhome_stop_timer()
    {
        local e_s=$((SECONDS - usrhome_cmd_start_time))

        local s=$((e_s % 60))
        local m=$(((e_s / 60) % 60))
        local h=$((e_s / 3600))

        # Format elapsed according to the elapsed time elements
        if   ((h > 0)); then et=${h}h${m}m${s}s  # example: 1h2m3s
        elif ((m > 0)); then et=${m}m${s}s       # example: 1m2s
        else  et=${s}s                           # example: 1s
        fi
        elapsed=",et:${et}"

        unset usrhome_cmd_start_time
    }
else
    # Use the date or gdate program, as identified in ${timer_fct}
    # The Linux date and GNU gdate provides millisecond resolution.
    get_current_time()
    {
        if [ "$timer_fct" = "gdate" ]; then
            current_time="$(gdate +%s%3N)"
        elif [ "$timer_fct" = "date" ]; then
            current_time="$(date +%s%3N)"
        else
            usrhome_printf_error "BUG detected in time management in %s\n" "$USRHOME_DIR/dot/bashrc.bash"
            usrhome_printf_stderr "\t Please report it in USRHOME Github project.\n"
        fi
    }

    usrhome_start_timer()
    {
        get_current_time
        usrhome_cmd_start_time=${usrhome_cmd_start_time:-$current_time}
        unset current_time
    }

    # Stop timer and compute elapsed time.
    # Format `elapsed' according to the elapsed time elements.
    # Use quickest code possible (all internal bash code)
    # to prevent race condition problems when a fast command
    # is piped into another.
    # Also unset usrhome_cmd_start_time and current_time to prevent
    # use of an old value (some sort of use-after-free problem) and
    # unset them as soon as possible to also limit probability of
    # race condition of their reuse.
    usrhome_stop_timer()
    {
        get_current_time
        local e_ms="$((current_time - usrhome_cmd_start_time))"
        unset usrhome_cmd_start_time
        unset current_time

        local e_s=$((e_ms / 1000))
        local ms=$((e_ms % 1000))
        local s=$((e_s % 60))
        local m=$(((e_s / 60) % 60))
        local h=$((e_s / 3600))
        if ((ms < 10)); then
            ms="00${ms}"
        elif ((ms < 100)); then
            ms="0${ms}"
        fi

        if   ((m < 1)); then et=${s}.${ms}s        # example: 12.345s
        elif ((h < 1)); then et=${m}m${s}.${ms}s   # example: 1m12.023s
        else                 et=${h}h${m}m${s}s    # example: 1h2m3s
        fi
        # shellcheck disable=SC2034
        elapsed=",et:${et}"
    }
fi

# Schedule execution of usrhome_start_timer when a command is about to execute.
trap 'usrhome_start_timer' DEBUG

# PROMPT_COMMAND is a command executed just before the prompt
# Use it to compute execution time and store result inside
# the variable elapsed to use inside the prompt itself: PS1
# The PROMPT_COMMAND variable may be a command string or an array of commands.
# Check if it is an array and if so append the command to it, otherwise set it as a single command.
if [[ $(declare -p PROMPT_COMMAND 2>/dev/null) =~ ^declare\ -[^[:space:]]*a[^[:space:]]*\ PROMPT_COMMAND(=|$) ]]; then
    PROMPT_COMMAND+=(usrhome_stop_timer)
else
    # shellcheck disable=SC2178
    PROMPT_COMMAND="usrhome_stop_timer"
fi

# Ref: Bash Prompt Escape Sequences:
#  See: https://www.gnu.org/software/bash/manual/html_node/Controlling-the-Prompt.html
#
# \d - Current date
# \h - Host name (hostname -s)
# \H - host name (hostname)
# \j - number of jobs managed by the shell
# \s - the name of the shell : basename of $0
# \t - Current time - 24-hour HH:MM:SS
# \T - Current time - 12-hour HH:MM:SS
# \@ - Current time - 12-hour am/pm
# \u - User name
# \v - version of Bash
# \V Release of Bash, version + patchlevel
# \W - Current working directory (ie: Desktop/)
# \w - Current working directory, full path (ie: /Users/Admin/Desktop)
# \! - History number of this command
# \# - Command number of this command
# \\$ - if the effective uid is 0: #, otherwise $. NOTE: the \ has to be escaped for $
# \\ - a backslash
# \[ - Begin sequence of non-printing characters.  Could be used to embed terminal control sequence into the prompt.
# \] - End of sequence
#
# Setting Terminal title to TITLE===>:    "\e]2;TITLE\a"
# - TITLE can include prompt escape sequences shown above
# - title_text := text taken from set_title arguments,
#                 included inside TITLE within the escape sequence selected for the prompt.
#
# - The set_title() function set title_text from its arguments ("$*")
#   and then update the PS1 prompt variable to create a terminal title
#   that dynamically updates on each command (via the prompt).
#
# \$(?) : delay execution of $? when PS1 is evaluated (at the prompt)
#         to show the exit code of the command that was just completed.
#
# Aside from the above codes, it's possible to colorize the prompt
# with ANSI sequence color codes
# (see https://en.wikipedia.org/wiki/ANSI_escape_code)
#
# For using this coloring method:
# \e[     - start color scheme
#   0;32  - color (green)
#   m     - end of color
# ...  prompt
# \e[m  - stop color scheme
#
# For example:
#
#  - Red         : '\[\e[0;31m\]'
#  - Green       : '\[\e[0;32m\]'
#  - Magenta     : '\[\e[0;35m\]'
#  - End of Color: '\[\e[0m\]
#  - Start bold  : '\[$(tput bold)\]'
#  - End   bold  : '\[$(tput sgr0)\]'

# We can also use the tput command, which allows
# putting the prompt in bold. tput sgr0 resets the coloring.
#
#
#
# The code provides 2 already defined prompt, selected by the value
# of USRHOME_PROMPT_MODEL

# PROMPT MODEL 1: No color, no bolding, exit code, shell level, jobs, date, time.
# Prompt commands are intentionally expanded when Bash displays PS1.
# shellcheck disable=SC2016,SC2089
USRHOME_BASH_PROMPT1='$(\
ec=${?}; \
if [ "$USRHOME_PROMPT_SHOW_USR_HOST" = "1" ]; then \
  printf ">%d, L${SHLVL}, \jj, \u@\h, \d@\t [\w]\nbash\\$" ${ec};  \
else \
  printf ">%s, L${SHLVL}, \jj, \d,\t [\w]\nbash\\$" ${ec};  \
fi; \
) '

# PROMPT MODEL 2: With color, bolding and logic.
#                 This prompt reports last command execute time in seconds.
# shellcheck disable=SC2016,SC2089
USRHOME_BASH_PROMPT2='$(\
ec=${?}; \
if [ ${ec} == 0 ]; then \
  echo -n "\[\e[0;32m\]"; \
else \
  echo -n "\[\e[0;31m\]"; \
fi; \
printf "\[$(tput bold)\]>%2X\[\e[0m\]\[$(tput sgr0)\]%s,L${SHLVL},\jj \[$(tput bold)\]" ${ec} ${elapsed}; \
if [ "$USRHOME_PROMPT_SHOW_USR_HOST" = "1" ]; then \
  printf "\u@\h@\t[\w]\[$(tput sgr0)\]\n";  \
else \
  printf "\t[\w]\[$(tput sgr0)\]\n";  \
fi; \
if [ "$EUID" -ne 0 ]; then \
  if [ ${ec} == 0 ]; then \
    echo "\[\e[0;32m\]bash$\[\e[0m\]"; \
  else \
    echo "\[\e[0;31m\]bash$\[\e[0m\]"; \
  fi; \
else \
  echo "\[\e[0;35m\]\[$(tput bold)\]bash#\[$(tput sgr0)\]\[\e[0m\]"; \
fi;\
) '


# PROMPT MODEL 3: With bolding and logic, but no color unless in root.
#                 This prompt reports last command execute time in seconds.
# shellcheck disable=SC2016,SC2089
USRHOME_BASH_PROMPT3='$(\
ec=${?}; \
printf "\[$(tput bold)\]>%2X\[$(tput sgr0)\]%s,L${SHLVL},\jj \[$(tput bold)\]" ${ec} ${elapsed}; \
if [ "$USRHOME_PROMPT_SHOW_USR_HOST" = "1" ]; then \
  printf "\u@\h@\t[\w]\[$(tput sgr0)\]\n";  \
else \
  printf "\t[\w]\[$(tput sgr0)\]\n";  \
fi; \
if [ "$EUID" -ne 0 ]; then \
  echo "\[$(tput bold)\]bash$\[$(tput sgr0)\]"; \
else \
  if [ ${ec} == 0 ]; then \
     echo "\[\e[0;35m\]\[$(tput bold)\]bash#\[$(tput sgr0)\]\[\e[0m\]"; \
  else \
     echo "\[\e[0;31m\]\[$(tput bold)\]bash#\[$(tput sgr0)\]\[\e[0m\]"; \
  fi; \
fi;\
) '



# Dynamically change prompt.
# Support "$USRHOME_DIR/ibin/setfor-prompt-model-to":
#  Use  $USRHOME_PROMPT_MODEL_OVERRIDE if it exists,
#   otherwise use $USRHOME_PROMPT_MODEL.

usrhome-select-bash-prompt()
{
    # To support Emacs Tramp (which sets TERM to "dumb"), use a very simple prompt
    # to avoid confusing Tramp's prompt parsing.
    # However, when the shell is running inside Emacs don't do it as it may be
    # the shell-mode buffer.
    if [ "$TERM" = "dumb" ] && [ -z "$INSIDE_EMACS" ] ; then
        PS1='$ '
        export PS1
        PROMPT='$ '
        export PROMPT
    else
        if [ "$SHELL_IS_INTERACTIVE" = "true" ]; then
            if [ -n "$USRHOME_PROMPT_MODEL_OVERRIDE" ]; then
                model="$USRHOME_PROMPT_MODEL_OVERRIDE"
            else
                model="$USRHOME_PROMPT_MODEL"
            fi
            case "$model" in
                0 )
                # No prompt identified by USRHOME
                # It can be set by "$USRHOME_DIR_USRCFG/do-user-bashrc.bash"
                # which could be the original users ~/.bashrc file.
                # If that is not set, the default bash prompt is used.
                ;;

                1)
                    PS1=${USRHOME_BASH_PROMPT1}
                    # shellcheck disable=SC2090
                    export PS1
                    ;;

                3)
                    PS1=${USRHOME_BASH_PROMPT3}
                    # shellcheck disable=SC2090
                    export PS1
                    ;;

                2 | *)
                    # default (also model 2).  Activates that explicitly.
                    PS1=${USRHOME_BASH_PROMPT2}
                    # shellcheck disable=SC2090
                    export PS1
                    ;;
            esac
        fi
    fi
    # The first selector call occurs before the title helpers are sourced.
    if declare -F usrhome__bash_title_attach >/dev/null; then
        usrhome__bash_title_attach
    fi
}

# Activate selected prompt
usrhome-select-bash-prompt

# Cleanup
unset ec



# Topic: Title
# ------------
# Define set_title() and ssh4__remote()
# shellcheck source=../ibin/setfor-bash-common
. "$USRHOME_DIR/ibin/setfor-bash-common"

# Activate dynamic tracking title as soon as Bash takes over.
# Use a empty default Title Text.
# Inside a GNU screen we'll see the GNU screen session title if there's one.
set_title ""

# ----------------------------------------------------------------------------
# Topic: emacs-eat integration
# ----------------------------

if [ "${INSIDE_EMACS/*,/}" = "eat" ] && [ -n "$EAT_SHELL_INTEGRATION_DIR" ]; then
    if [ -d "$EAT_SHELL_INTEGRATION_DIR" ]; then
        if [ "$SHELL_IS_INTERACTIVE" = "true" ]; then
            printf -- ".  Activating emacs-eat integration.\n"
            # shellcheck disable=SC1091
            . "$EAT_SHELL_INTEGRATION_DIR/bash"
        fi
    fi
fi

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
unset script

usrhome_trace_out
# ----------------------------------------------------------------------------
# Local Variables:
# sh-shell: bash
# End:
