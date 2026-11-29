#!/bin/bash
# ==============================================================================
# Script Name : backup_rotate.sh
# Description : Automated Backup and Rotation System using tar, gzip, find,
#               sort, head/tail, rm, and mail/sendmail notifications.
# Compatibility: Designed to work on both macOS (Bash 3.2+) and Linux (Bash 4/5).
# ==============================================================================

# ------------------------------------------------------------------------------
# 1. CONFIGURATION VARIABLES
# ------------------------------------------------------------------------------
# Resolve the directory where this script resides so default paths always work,
# even when invoked from cron with a different working directory.
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Default source folder to back up (can be overridden by CLI argument $1)
DEFAULT_SOURCE_DIR="${SCRIPT_DIR}/sample_project"

# Default destination folder for backups (can be overridden by CLI argument $2)
DEFAULT_BACKUP_DIR="${SCRIPT_DIR}/backups"

# Log file location
LOG_DIR="${SCRIPT_DIR}/logs"
LOG_FILE="${LOG_DIR}/backup.log"

# Number of latest valid backups to retain
RETENTION_COUNT=5

# Administrator email address for backup status notifications
ADMIN_EMAIL="prajwalmali25@gmail.com"

# Current date and timestamp (portable across macOS BSD date and Linux GNU date)
CURRENT_DATE="$(date +%Y-%m-%d)"
BACKUP_FILENAME="backup_${CURRENT_DATE}.tar.gz"

# Exit codes (meaningful codes for scripts, monitoring, and cron logs)
EXIT_SUCCESS=0
EXIT_INVALID_ARGS=1
EXIT_SOURCE_MISSING=2
EXIT_DEST_ERROR=3
EXIT_ARCHIVE_FAILED=4
EXIT_VERIFY_FAILED=5
EXIT_RETENTION_FAILED=6

# Runtime state variables populated during execution
MODE="full"
SOURCE_DIR=""
BACKUP_DIR=""
BACKUP_PATH=""

# ------------------------------------------------------------------------------
# 2. LOGGING AND UTILITY FUNCTIONS
# ------------------------------------------------------------------------------

# Ensure the log directory and log file exist before logging
init_logging() {
    if [ ! -d "$LOG_DIR" ]; then
        mkdir -p "$LOG_DIR" 2>/dev/null
    fi
    if [ ! -f "$LOG_FILE" ]; then
        touch "$LOG_FILE" 2>/dev/null
    fi
}

# Write a timestamped message to both terminal output and backup.log
log_message() {
    local level="$1"
    local message="$2"
    local timestamp
    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
    local formatted="[${timestamp}] [${level}] ${message}"

    if [ "$level" = "ERROR" ]; then
        printf '%s\n' "$formatted" >&2
    else
        printf '%s\n' "$formatted"
    fi

    # Append to log file if writable
    if [ -w "$LOG_FILE" ] || [ -w "$LOG_DIR" ]; then
        printf '%s\n' "$formatted" >> "$LOG_FILE" 2>/dev/null
    fi
}

# Print usage instructions for the user
print_usage() {
    cat <<EOF
Usage:
  $(basename "$0") [SOURCE_DIR] [BACKUP_DIR]
  $(basename "$0") --retention-only [BACKUP_DIR]
  $(basename "$0") --help

Options:
  SOURCE_DIR         Directory to back up (default: ${DEFAULT_SOURCE_DIR})
  BACKUP_DIR         Destination directory for backups (default: ${DEFAULT_BACKUP_DIR})
  --retention-only   Run only the retention policy on BACKUP_DIR (for safe testing)
  -h, --help         Show this help message and exit
EOF
}

# ------------------------------------------------------------------------------
# 3. ARGUMENT PARSING AND VALIDATION FUNCTIONS
# ------------------------------------------------------------------------------

parse_arguments() {
    if [ $# -eq 0 ]; then
        SOURCE_DIR="$DEFAULT_SOURCE_DIR"
        BACKUP_DIR="$DEFAULT_BACKUP_DIR"
        return "$EXIT_SUCCESS"
    fi

    case "$1" in
        -h|--help)
            print_usage
            exit "$EXIT_SUCCESS"
            ;;
        --retention-only)
            MODE="retention_only"
            if [ $# -gt 2 ]; then
                log_message "ERROR" "Too many arguments for --retention-only."
                print_usage
                return "$EXIT_INVALID_ARGS"
            fi
            BACKUP_DIR="${2:-$DEFAULT_BACKUP_DIR}"
            return "$EXIT_SUCCESS"
            ;;
        -*)
            log_message "ERROR" "Unknown option: $1"
            print_usage
            return "$EXIT_INVALID_ARGS"
            ;;
        *)
            if [ $# -gt 2 ]; then
                log_message "ERROR" "Too many arguments provided."
                print_usage
                return "$EXIT_INVALID_ARGS"
            fi
            SOURCE_DIR="$1"
            BACKUP_DIR="${2:-$DEFAULT_BACKUP_DIR}"
            return "$EXIT_SUCCESS"
            ;;
    esac
}

# Verify that the source directory exists, is a directory, and is readable
validate_source_directory() {
    if [ -z "$SOURCE_DIR" ]; then
        log_message "ERROR" "Source directory path is empty."
        return "$EXIT_SOURCE_MISSING"
    fi

    if [ ! -e "$SOURCE_DIR" ]; then
        log_message "ERROR" "Source directory does not exist: $SOURCE_DIR"
        return "$EXIT_SOURCE_MISSING"
    fi

    if [ ! -d "$SOURCE_DIR" ]; then
        log_message "ERROR" "Source path is not a directory: $SOURCE_DIR"
        return "$EXIT_SOURCE_MISSING"
    fi

    if [ ! -r "$SOURCE_DIR" ]; then
        log_message "ERROR" "Source directory is not readable (permission denied): $SOURCE_DIR"
        return "$EXIT_SOURCE_MISSING"
    fi

    # Normalize to an absolute path without trailing slash
    local resolved_source
    resolved_source="$(cd "$SOURCE_DIR" 2>/dev/null && pwd)"
    if [ -z "$resolved_source" ]; then
        log_message "ERROR" "Unable to resolve source directory path: $SOURCE_DIR"
        return "$EXIT_SOURCE_MISSING"
    fi
    SOURCE_DIR="$resolved_source"

    log_message "INFO" "Validated source directory: $SOURCE_DIR"
    return "$EXIT_SUCCESS"
}

# Create backup destination if missing, validate safety, and confirm write access
prepare_backup_directory() {
    if [ -z "$BACKUP_DIR" ]; then
        log_message "ERROR" "Backup destination directory path is empty."
        return "$EXIT_DEST_ERROR"
    fi

    if [ ! -d "$BACKUP_DIR" ]; then
        log_message "INFO" "Backup directory not found. Creating: $BACKUP_DIR"
        if ! mkdir -p "$BACKUP_DIR" 2>/dev/null; then
            log_message "ERROR" "Failed to create backup directory: $BACKUP_DIR"
            return "$EXIT_DEST_ERROR"
        fi
    fi

    if [ ! -w "$BACKUP_DIR" ]; then
        log_message "ERROR" "Backup directory is not writable (permission denied): $BACKUP_DIR"
        return "$EXIT_DEST_ERROR"
    fi

    local resolved_backup
    resolved_backup="$(cd "$BACKUP_DIR" 2>/dev/null && pwd)"
    if [ -z "$resolved_backup" ]; then
        log_message "ERROR" "Unable to resolve backup directory path: $BACKUP_DIR"
        return "$EXIT_DEST_ERROR"
    fi

    # Safety check: never allow critical system or home root directories as backup targets
    case "$resolved_backup" in
        /|/bin|/boot|/dev|/etc|/home|/lib|/opt|/proc|/root|/sbin|/sys|/tmp|/usr|/var|/Users|"$HOME")
            log_message "ERROR" "Unsafe backup directory refused: $resolved_backup"
            return "$EXIT_DEST_ERROR"
            ;;
    esac

    BACKUP_DIR="$resolved_backup"
    BACKUP_PATH="${BACKUP_DIR}/${BACKUP_FILENAME}"
    log_message "INFO" "Validated backup destination: $BACKUP_DIR"
    return "$EXIT_SUCCESS"
}

# ------------------------------------------------------------------------------
# 4. BACKUP CREATION AND VERIFICATION FUNCTIONS
# ------------------------------------------------------------------------------

# Compress the source directory into backup_YYYY-MM-DD.tar.gz using tar and gzip
create_backup_archive() {
    local source_parent
    local source_base
    source_parent="$(dirname "$SOURCE_DIR")"
    source_base="$(basename "$SOURCE_DIR")"

    log_message "INFO" "Starting compressed backup of '$SOURCE_DIR' -> '$BACKUP_PATH'"

    # COPYFILE_DISABLE=1 prevents macOS bsdtar from adding ._ AppleDouble metadata files;
    # Linux GNU tar simply ignores this environment variable.
    if ! COPYFILE_DISABLE=1 tar -czf "$BACKUP_PATH" -C "$source_parent" "$source_base"; then
        log_message "ERROR" "Archive creation failed for: $BACKUP_PATH"
        return "$EXIT_ARCHIVE_FAILED"
    fi

    log_message "INFO" "Archive created successfully: $BACKUP_PATH"
    return "$EXIT_SUCCESS"
}

# Confirm that the archive exists, is non-empty, and passes gzip/tar integrity check
verify_backup_archive() {
    if [ ! -f "$BACKUP_PATH" ]; then
        log_message "ERROR" "Verification failed: archive file does not exist ($BACKUP_PATH)"
        return "$EXIT_VERIFY_FAILED"
    fi

    if [ ! -s "$BACKUP_PATH" ]; then
        log_message "ERROR" "Verification failed: archive file is empty ($BACKUP_PATH)"
        return "$EXIT_VERIFY_FAILED"
    fi

    if ! tar -tzf "$BACKUP_PATH" >/dev/null 2>&1; then
        log_message "ERROR" "Verification failed: archive is corrupted or unreadable ($BACKUP_PATH)"
        return "$EXIT_VERIFY_FAILED"
    fi

    local archive_size
    archive_size="$(ls -lh "$BACKUP_PATH" | awk '{print $5}')"
    log_message "INFO" "Archive verified with 'tar -tzf': $BACKUP_FILENAME (size: $archive_size)"
    return "$EXIT_SUCCESS"
}

# ------------------------------------------------------------------------------
# 5. BACKUP RETENTION POLICY FUNCTION
# ------------------------------------------------------------------------------

# Retain only the latest RETENTION_COUNT backups matching backup_YYYY-MM-DD.tar.gz.
# Uses find, sort, head, tail, and rm safely without touching source or unrelated files.
apply_retention_policy() {
    log_message "INFO" "Applying retention policy (keep latest ${RETENTION_COUNT} backups) in: $BACKUP_DIR"

    # Find only regular files in BACKUP_DIR (depth 1) matching backup_YYYY-MM-DD.tar.gz
    local sorted_backups
    sorted_backups="$(find "$BACKUP_DIR" -maxdepth 1 -type f -name 'backup_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9].tar.gz' | sort)"

    if [ -z "$sorted_backups" ]; then
        log_message "INFO" "No matching backup archives found in $BACKUP_DIR."
        return "$EXIT_SUCCESS"
    fi

    local total_count
    total_count="$(printf '%s\n' "$sorted_backups" | wc -l | tr -d ' ')"
    log_message "INFO" "Found ${total_count} matching backup archive(s)."

    if [ "$total_count" -le "$RETENTION_COUNT" ]; then
        log_message "INFO" "Total backups (${total_count}) <= retention limit (${RETENTION_COUNT}). No backups deleted."
        while IFS= read -r kept_file; do
            if [ -n "$kept_file" ]; then
                log_message "INFO" "RETAINED: $(basename "$kept_file")"
            fi
        done <<EOF
$sorted_backups
EOF
        return "$EXIT_SUCCESS"
    fi

    local delete_count=$((total_count - RETENTION_COUNT))
    local files_to_delete
    local files_to_retain

    # Because ISO dates (YYYY-MM-DD) sort chronologically, oldest are at the top (head)
    # and newest are at the bottom (tail).
    files_to_delete="$(printf '%s\n' "$sorted_backups" | head -n "$delete_count")"
    files_to_retain="$(printf '%s\n' "$sorted_backups" | tail -n "$RETENTION_COUNT")"

    while IFS= read -r kept_file; do
        if [ -n "$kept_file" ]; then
            log_message "INFO" "RETAINED: $(basename "$kept_file")"
        fi
    done <<EOF
$files_to_retain
EOF

    while IFS= read -r old_file; do
        if [ -z "$old_file" ]; then
            continue
        fi

        # Double-check filename pattern and file type before deleting
        local old_base
        old_base="$(basename "$old_file")"
        case "$old_base" in
            backup_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9].tar.gz)
                if [ -f "$old_file" ]; then
                    if rm -f -- "$old_file"; then
                        log_message "INFO" "DELETED : $old_base"
                    else
                        log_message "ERROR" "Failed to delete old backup: $old_file"
                        return "$EXIT_RETENTION_FAILED"
                    fi
                fi
                ;;
            *)
                log_message "WARN" "Skipped unexpected file during retention: $old_base"
                ;;
        esac
    done <<EOF
$files_to_delete
EOF

    return "$EXIT_SUCCESS"
}

# ------------------------------------------------------------------------------
# 6. EMAIL NOTIFICATION FUNCTION
# ------------------------------------------------------------------------------

# Send status email via 'mail' or 'sendmail'. Never falsely claim success if
# the mailer is missing or returns an error.
send_email_notification() {
    local status="$1"
    local details="$2"
    local host_name
    host_name="$(hostname)"
    local subject="[Backup ${status}] ${BACKUP_FILENAME} on ${host_name}"
    local body

    body=$(cat <<EOF
Automated Backup & Rotation Report
----------------------------------
Status       : ${status}
Date         : ${CURRENT_DATE}
Timestamp    : $(date '+%Y-%m-%d %H:%M:%S')
Host         : ${host_name}
Source Dir   : ${SOURCE_DIR:-N/A}
Backup File  : ${BACKUP_FILENAME}
Backup Path  : ${BACKUP_PATH:-N/A}
Details      : ${details}
EOF
)

    local mailer_output
    local mailer_rc

    if command -v mail >/dev/null 2>&1; then
        mailer_output="$(printf '%s\n' "$body" | mail -s "$subject" "$ADMIN_EMAIL" 2>&1)"
        mailer_rc=$?
        if [ "$mailer_rc" -eq 0 ]; then
            log_message "INFO" "Email command ('mail') submitted notification to ${ADMIN_EMAIL} (exit code 0). Note: actual inbox delivery depends on local MTA/SMTP configuration."
        else
            log_message "WARN" "Email notification via 'mail' failed (exit code ${mailer_rc}): ${mailer_output}"
        fi
    elif command -v sendmail >/dev/null 2>&1 || [ -x /usr/sbin/sendmail ]; then
        local sendmail_bin
        sendmail_bin="$(command -v sendmail 2>/dev/null || printf '%s' "/usr/sbin/sendmail")"
        mailer_output="$(printf 'To: %s\nSubject: %s\n\n%s\n' "$ADMIN_EMAIL" "$subject" "$body" | "$sendmail_bin" -t 2>&1)"
        mailer_rc=$?
        if [ "$mailer_rc" -eq 0 ]; then
            log_message "INFO" "Email command ('sendmail') submitted notification to ${ADMIN_EMAIL} (exit code 0). Note: actual inbox delivery depends on local MTA/SMTP configuration."
        else
            log_message "WARN" "Email notification via 'sendmail' failed (exit code ${mailer_rc}): ${mailer_output}"
        fi
    else
        log_message "WARN" "Neither 'mail' nor 'sendmail' is installed. Notification was NOT sent."
    fi
}

# ------------------------------------------------------------------------------
# 7. MAIN EXECUTION WORKFLOW
# ------------------------------------------------------------------------------

main() {
    init_logging
    log_message "INFO" "=== Backup & Rotation Job Started ==="

    parse_arguments "$@"
    local rc=$?
    if [ "$rc" -ne "$EXIT_SUCCESS" ]; then
        exit "$rc"
    fi

    if [ "$MODE" = "retention_only" ]; then
        prepare_backup_directory
        rc=$?
        if [ "$rc" -ne "$EXIT_SUCCESS" ]; then
            exit "$rc"
        fi

        apply_retention_policy
        rc=$?
        log_message "INFO" "=== Retention-Only Job Finished (exit code ${rc}) ==="
        exit "$rc"
    fi

    validate_source_directory
    rc=$?
    if [ "$rc" -ne "$EXIT_SUCCESS" ]; then
        send_email_notification "FAILED" "Source directory validation failed for '${SOURCE_DIR}' (exit code ${rc})."
        exit "$rc"
    fi

    prepare_backup_directory
    rc=$?
    if [ "$rc" -ne "$EXIT_SUCCESS" ]; then
        send_email_notification "FAILED" "Backup destination preparation failed for '${BACKUP_DIR}' (exit code ${rc})."
        exit "$rc"
    fi

    create_backup_archive
    rc=$?
    if [ "$rc" -ne "$EXIT_SUCCESS" ]; then
        send_email_notification "FAILED" "tar/gzip archive creation failed for '${BACKUP_PATH}' (exit code ${rc})."
        exit "$rc"
    fi

    verify_backup_archive
    rc=$?
    if [ "$rc" -ne "$EXIT_SUCCESS" ]; then
        send_email_notification "FAILED" "Archive verification failed for '${BACKUP_PATH}' (exit code ${rc})."
        exit "$rc"
    fi

    apply_retention_policy
    rc=$?
    if [ "$rc" -ne "$EXIT_SUCCESS" ]; then
        send_email_notification "FAILED" "Backup created, but retention cleanup failed in '${BACKUP_DIR}' (exit code ${rc})."
        exit "$rc"
    fi

    send_email_notification "SUCCESS" "Backup created, verified with tar -tzf, and retention policy (keep latest ${RETENTION_COUNT}) applied."
    log_message "INFO" "=== Backup & Rotation Job Completed Successfully ==="
    exit "$EXIT_SUCCESS"
}

main "$@"
