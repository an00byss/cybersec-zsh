# ================================================================
# CYBERSEC LOGGING MODULE
# ================================================================
# Provides comprehensive command logging for security auditing
# ================================================================

# zsh/datetime gives us strftime without forking `date`
zmodload zsh/datetime 2>/dev/null || true

# Configuration (user overrides set before this file loads are honored)
CYBERSEC_LOG_DIR="${CYBERSEC_LOG_DIR:-$HOME/.zsh_logs}"
CYBERSEC_AUDIT_LOG="${CYBERSEC_LOG_DIR}/zsh-audit.log"
CYBERSEC_ERROR_LOG="${CYBERSEC_LOG_DIR}/zsh-errors.log"
CYBERSEC_LOGGING_ENABLED="${CYBERSEC_LOGGING_ENABLED:-true}"

# Create log directory
mkdir -p "$CYBERSEC_LOG_DIR"
chmod 700 "$CYBERSEC_LOG_DIR"

# Compute the daily log filename on demand so a shell left open past
# midnight writes to the correct file.
function cybersec_log_file() {
    print -rn -- "${CYBERSEC_LOG_DIR}/zsh-commands-$(strftime %Y-%m-%d $EPOCHSECONDS 2>/dev/null || date +%Y-%m-%d).log"
}

# Kept for compatibility (e.g. quicklog): the current daily log path.
CYBERSEC_LOG_FILE="$(cybersec_log_file)"

# ================================================================
# LOGGING FUNCTIONS
# ================================================================

# Append a line to a log file, creating it with 600 permissions
function cybersec_write_log() {
    local file=$1 line=$2
    if [[ ! -f "$file" ]]; then
        ( umask 077; : >> "$file" )
    fi
    print -r -- "$line" >> "$file"
}

# Best-effort redaction of secrets before they hit the log
function cybersec_redact_secrets() {
    emulate -L zsh -o extended_glob
    local cmd=$1
    # Identifiers containing a secret keyword, followed by a separator
    # and a value: API_KEY=x, AWS_SECRET_ACCESS_KEY=x, token: x, ...
    cmd="${cmd//(#m)(#i)(password|passwd|token|secret|authorization|api[-_]key)[A-Za-z0-9_]#[=: ]##[^ ]##/[REDACTED]}"
    # attached -p<secret> flags (e.g. mysql -pSecret)
    cmd="${cmd//(#m)(#i) -p[^ ]##/ -p[REDACTED]}"
    # -r: never re-interpret the escape sequences (e.g. \n) we produce
    print -rn -- "$cmd"
}

# Log command before execution
function cybersec_log_preexec() {
    if [[ "$CYBERSEC_LOGGING_ENABLED" != "true" ]]; then
        return
    fi

    local timestamp=$(strftime '%Y-%m-%d %H:%M:%S' $EPOCHSECONDS 2>/dev/null || date '+%Y-%m-%d %H:%M:%S')
    # $USER, $HOST, $PWD and $TTY are zsh builtins: no forks needed
    local username=${USER:-unknown}
    local hostname=${HOST:-unknown}
    local pwd_path=$PWD
    # Escape embedded newlines so one command can never forge extra
    # log lines in the audit trail
    local command_line="${1//$'\n'/\\n}"
    command_line="$(cybersec_redact_secrets "$command_line")"
    local pid=$$
    local parent_pid=$PPID
    local tty=${TTY:-unknown}
    local ssh_info="${SSH_CLIENT:-LOCAL}"

    # Create log entry
    local log_entry="[${timestamp}] USER=${username} HOST=${hostname} TTY=${tty} SSH=${ssh_info} PID=${pid} PPID=${parent_pid} PWD=${pwd_path} CMD=${command_line}"

    # Write to daily log (filename computed per write for date rollover)
    cybersec_write_log "$(cybersec_log_file)" "$log_entry"

    # Write to audit log if privileged
    if [[ $EUID -eq 0 ]]; then
        cybersec_write_log "$CYBERSEC_AUDIT_LOG" "[ROOT] $log_entry"
    fi

    # Check for potentially dangerous commands
    cybersec_check_dangerous_command "$command_line" "$timestamp"
}

# Log command completion
function cybersec_log_precmd() {
    local exit_code=$?

    if [[ "$CYBERSEC_LOGGING_ENABLED" != "true" ]]; then
        return
    fi

    local timestamp=$(strftime '%Y-%m-%d %H:%M:%S' $EPOCHSECONDS 2>/dev/null || date '+%Y-%m-%d %H:%M:%S')

    # Log errors
    if [[ $exit_code -ne 0 ]]; then
        local last_cmd=$(fc -ln -1)
        last_cmd="${last_cmd//$'\n'/\\n}"
        last_cmd="$(cybersec_redact_secrets "$last_cmd")"
        cybersec_write_log "$CYBERSEC_ERROR_LOG" "[${timestamp}] EXIT_CODE=${exit_code} CMD=${last_cmd}"
    fi
}

# ================================================================
# DANGEROUS COMMAND DETECTION (best-effort tripwire)
# ================================================================
# NOTE: this is a best-effort warning, NOT a security boundary.
# Determined users can always construct commands that evade pattern
# matching; the patterns below are normalized to catch common variants.
function cybersec_check_dangerous_command() {
    emulate -L zsh -o extended_glob
    local command=$1
    local timestamp=$2
    local is_dangerous=0

    # Normalize: collapse whitespace runs, strip leading whitespace and
    # leading wrapper words (sudo / command / builtin / \ prefix) so
    # trivial variants like "sudo  rm  -r  -f  /" still match.
    local norm=${command//[[:space:]]##/ }
    norm=${norm##[[:space:]]#}
    while [[ $norm == sudo\ * || $norm == command\ * || $norm == builtin\ * || $norm == \\* ]]; do
        norm=${norm#* }
    done

    # Check for dangerous command patterns using case statement
    case "$norm" in
        *"rm -rf /"* | *"rm -r -f /"* | *"rm -fr /"* | *"rm -rf --no-preserve-root"*)
            is_dangerous=1
            ;;
        *"dd if=/dev/zero"* | *"of=/dev/"*)
            is_dangerous=1
            ;;
        *"mkfs"*)
            is_dangerous=1
            ;;
        *":()"*":|:"*)
            is_dangerous=1
            ;;
        *"chmod -R 777"* | *"chmod 777"*)
            is_dangerous=1
            ;;
        *"wget"*"|"*"bash"* | *"curl"*"|"*"bash"* | *"wget"*"|"*"sh"* | *"curl"*"|"*"sh"*)
            is_dangerous=1
            ;;
        *"> /dev/sd"*)
            is_dangerous=1
            ;;
        *"shred"*)
            is_dangerous=1
            ;;
    esac

    # Log if dangerous
    if [[ $is_dangerous -eq 1 ]]; then
        local alert="[${timestamp}] [ALERT] DANGEROUS COMMAND DETECTED: ${command}"
        cybersec_write_log "$CYBERSEC_AUDIT_LOG" "$alert"

        # Try to send to syslog if logger is available
        if command -v logger &> /dev/null; then
            echo "$alert" | logger -t "CYBERSEC_ZSH" -p user.warning 2>/dev/null || true
        fi

        # Visual warning in terminal
        print -P "%F{red}⚠️  WARNING: Potentially dangerous command detected!%f"
    fi
}

# ================================================================
# LOG ROTATION
# ================================================================
function cybersec_rotate_logs() {
    local max_age_days=${1:-30}

    echo "Rotating logs older than ${max_age_days} days..."

    # Compress old logs
    find "$CYBERSEC_LOG_DIR" -name "zsh-commands-*.log" -mtime +${max_age_days} -exec gzip {} \; 2>/dev/null

    # Keep compressed logs for 90 days
    find "$CYBERSEC_LOG_DIR" -name "zsh-commands-*.log.gz" -mtime +90 -delete 2>/dev/null

    echo "✓ Log rotation complete."
}

# ================================================================
# LOG SEARCH UTILITIES
# ================================================================
function cybersec_search_logs() {
    local search_term=$1
    local days_back=${2:-7}

    if [[ -z "$search_term" ]]; then
        echo "Usage: cybersec_search_logs <search_term> [days_back]"
        echo "Example: cybersec_search_logs 'sudo' 7"
        return 1
    fi

    echo "Searching logs for: $search_term (last $days_back days)"
    echo "========================================================"

    # -e protects terms that start with '-'; -- ends option parsing
    find "$CYBERSEC_LOG_DIR" -name "zsh-commands-*.log" -mtime -${days_back} -type f -exec grep -i -e "$search_term" -- {} + 2>/dev/null

    # Search in compressed logs
    find "$CYBERSEC_LOG_DIR" -name "zsh-commands-*.log.gz" -mtime -${days_back} -type f -exec zgrep -i -e "$search_term" -- {} + 2>/dev/null
}

# Enhanced log search with filters
function cybersec_search_logs_advanced() {
    local search_term=$1
    local user_filter=$2
    local days_back=${3:-7}

    if [[ -z "$search_term" ]]; then
        echo "Usage: cybersec_search_logs_advanced <search_term> [user] [days_back]"
        echo "Example: cybersec_search_logs_advanced 'sudo' 'root' 7"
        return 1
    fi

    echo "Advanced search: $search_term"
    [[ -n "$user_filter" ]] && echo "User filter: $user_filter"
    echo "Days back: $days_back"
    echo "========================================================"

    local results=$(find "$CYBERSEC_LOG_DIR" -name "zsh-commands-*.log" -mtime -${days_back} -type f -exec grep -i -e "$search_term" -- {} + 2>/dev/null)

    if [[ -n "$user_filter" ]]; then
        echo "$results" | grep -e "USER=${user_filter}"
    else
        echo "$results"
    fi
}

# Search for root commands only
function cybersec_search_root_commands() {
    local days_back=${1:-7}

    echo "Root commands (last $days_back days)"
    echo "========================================================"

    find "$CYBERSEC_LOG_DIR" -name "zsh-commands-*.log" -mtime -${days_back} -type f -exec grep -e "\[ROOT\]" -- {} + 2>/dev/null | tail -50
}

# Search for failed commands
function cybersec_search_errors() {
    local days_back=${1:-7}

    echo "Failed commands (last $days_back days)"
    echo "========================================================"

    if [[ -f "$CYBERSEC_ERROR_LOG" ]]; then
        tail -100 "$CYBERSEC_ERROR_LOG"
    fi
}

# ================================================================
# SESSION LOGGING
# ================================================================
function cybersec_start_session_log() {
    if ! command -v script &> /dev/null; then
        echo "Error: 'script' command not found. Install it to use session logging."
        return 1
    fi

    local session_log="${CYBERSEC_LOG_DIR}/session-$(strftime %Y%m%d-%H%M%S $EPOCHSECONDS 2>/dev/null || date +%Y%m%d-%H%M%S)-$$.log"
    echo "Starting session log: $session_log"
    # util-linux and BSD `script` both accept: script -q <file>
    script -q "$session_log"
}

# ================================================================
# LOG ANALYSIS
# ================================================================
function cybersec_log_summary() {
    emulate -L zsh -o extended_glob
    local days=${1:-1}
    # Validate the day count before it reaches the glob qualifier
    [[ $days == <-> ]] || days=1

    echo "=== Log Summary (Last $days day(s)) ==="
    echo ""

    # Array glob: each match stays a separate element (unquoted scalar
    # expansion would collapse multiple files into one bogus filename)
    local -a log_files=( "$CYBERSEC_LOG_DIR"/zsh-commands-*.log(N.m-${days}) )

    if (( ${#log_files} == 0 )); then
        echo "No logs found for the specified period."
        return
    fi

    echo "Total commands executed:"
    cat -- "${log_files[@]}" 2>/dev/null | wc -l

    echo ""
    echo "Commands by user:"
    grep -h -e "USER=" -- "${log_files[@]}" 2>/dev/null | sed -n 's/.*USER=\([^ ]*\).*/\1/p' | sort | uniq -c | sort -rn

    echo ""
    echo "Most common commands:"
    grep -h -e "CMD=" -- "${log_files[@]}" 2>/dev/null | sed -n 's/.*CMD=\([^ ]*\).*/\1/p' | sort | uniq -c | sort -rn | head -10

    echo ""
    echo "SSH sessions:"
    grep -h -e "SSH=" -- "${log_files[@]}" 2>/dev/null | grep -v -e "SSH=LOCAL" | sed -n 's/.*SSH=\([^ ]*\).*/\1/p' | sort -u

    echo ""
    if [[ -f "$CYBERSEC_AUDIT_LOG" ]]; then
        local alerts=$(grep -c -e "\[ALERT\]" -- "$CYBERSEC_AUDIT_LOG" 2>/dev/null)
        echo "Security alerts: ${alerts:-0}"

        if [[ ${alerts:-0} -gt 0 ]]; then
            echo ""
            echo "Recent alerts:"
            grep -e "\[ALERT\]" -- "$CYBERSEC_AUDIT_LOG" | tail -5
        fi
    fi
}

# ================================================================
# EXPORT LOGS
# ================================================================
function cybersec_export_logs() {
    local days=${1:-7}
    local output_file="${2:-cybersec-logs-export-$(strftime %Y%m%d $EPOCHSECONDS 2>/dev/null || date +%Y%m%d).tar.gz}"

    echo "Exporting logs from last $days days..."

    local temp_dir=$(mktemp -d)

    # Copy recent logs
    find "$CYBERSEC_LOG_DIR" -name "*.log" -mtime -${days} -type f -exec cp {} "$temp_dir/" \;
    find "$CYBERSEC_LOG_DIR" -name "*.log.gz" -mtime -${days} -type f -exec cp {} "$temp_dir/" \;

    # Create archive
    tar -czf "$output_file" -C "$temp_dir" .

    # Cleanup
    rm -rf "$temp_dir"

    echo "✓ Logs exported to: $output_file"
}

# ================================================================
# ALIASES
# ================================================================
alias logsearch='cybersec_search_logs'
alias logsearch-advanced='cybersec_search_logs_advanced'
alias logsearch-root='cybersec_search_root_commands'
alias logsearch-errors='cybersec_search_errors'
alias logrotate='cybersec_rotate_logs'
alias logsummary='cybersec_log_summary'
alias logexport='cybersec_export_logs'
alias logsession='cybersec_start_session_log'

# ================================================================
# REGISTER HOOKS
# ================================================================
autoload -Uz add-zsh-hook
add-zsh-hook preexec cybersec_log_preexec
add-zsh-hook precmd cybersec_log_precmd

# ================================================================
# STARTUP MESSAGE
# ================================================================
print -P "%F{green}✓%f CyberSec Logging Module Loaded"
print -P "  Log Directory: %F{cyan}${CYBERSEC_LOG_DIR}%f"
print -P "  Daily Log: %F{cyan}$(basename "$(cybersec_log_file)")%f"

# Log the shell startup (no `local`: this block runs at file scope)
if [[ "$CYBERSEC_LOGGING_ENABLED" == "true" ]]; then
    cybersec_write_log "$(cybersec_log_file)" "[$(strftime '%Y-%m-%d %H:%M:%S' $EPOCHSECONDS 2>/dev/null || date '+%Y-%m-%d %H:%M:%S')] [SHELL_START] USER=${USER:-unknown} HOST=${HOST:-unknown} TTY=${TTY:-unknown} PID=$$"
fi
