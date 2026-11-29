
#!/bin/bash

# ==========================================
# Project: System Monitoring Report
# File: system_report.sh
# Purpose: Monitor system information, disk
# usage, and service status.
# ==========================================

# Configuration
SERVICE_NAME="${1:-nginx}"
DISK_THRESHOLD=80
MAX_RETRIES=3
LOG_FILE="$(cd "$(dirname "$0")" && pwd)/system_report.log"

# Display output on terminal and save it in log file
LOG_FILE="$LOG_FILE"

# Logging function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

# Check required commands
for command in date who df awk pgrep; do
    if ! command -v "$command" >/dev/null 2>&1; then
        log "ERROR: Required command '$command' not found."
        exit 1
    fi
done

echo "=========================================="
echo "          SYSTEM MONITORING REPORT"
echo "=========================================="

# Q1: Display system information
log "Current Date and Time:"
date

log "Logged-in Users:"
who || log "WARNING: Unable to retrieve logged-in users."

log "System Load:"
uptime || log "WARNING: Unable to retrieve system load."

log() {
    message="[$(date '+%Y-%m-%d %H:%M:%S')] $1"
    echo "$message" | tee -a "$LOG_FILE"
}

# Q2: Check disk usage
echo ""
log "Checking Disk Usage..."

df -h

log "Checking partitions above ${DISK_THRESHOLD}% usage..."

disk_alerts=$(df -P -h | awk -v limit="$DISK_THRESHOLD" '
    NR > 1 {
        usage = $5
        gsub(/%/, "", usage)

        if (usage ~ /^[0-9]+$/ && usage + 0 > limit &&
            $1 ~ /^\/dev\//) {
            print $0
        }
    }
')

if [ -n "$disk_alerts" ]; then
    log "WARNING: Disk usage exceeds ${DISK_THRESHOLD}%!"
    echo "$disk_alerts"
else
    log "SUCCESS: No partition exceeds ${DISK_THRESHOLD}%."
fi


# Q3: Check service status
echo ""
log "Checking service: $SERVICE_NAME"

check_service() {
    if [ "$(uname -s)" = "Darwin" ]; then
        brew services list | awk -v service="$SERVICE_NAME" '
            $1 == service && $2 == "started" { found=1 }
            END { exit !found }
        '
    else
        pgrep -f "$SERVICE_NAME" >/dev/null 2>&1
    fi
}

if check_service; then
    log "SUCCESS: $SERVICE_NAME is running."
else
    log "WARNING: $SERVICE_NAME is not running."
    log "Attempting to restart $SERVICE_NAME..."

    if [ "$(uname -s)" = "Darwin" ]; then
        if brew services restart "$SERVICE_NAME"; then
            restart_success=true
        else
            restart_success=false
        fi
    elif command -v systemctl >/dev/null 2>&1; then
        if sudo systemctl restart "$SERVICE_NAME"; then
            restart_success=true
        else
            restart_success=false
        fi
    else
        restart_success=false
        log "ERROR: No supported service manager found."
    fi

    if [ "$restart_success" = true ]; then
        attempt=1

        while [ "$attempt" -le "$MAX_RETRIES" ]; do
            sleep 2

            if check_service; then
                log "SUCCESS: $SERVICE_NAME restarted successfully."
                break
            fi

            log "Attempt $attempt: Service is still not running."
            attempt=$((attempt + 1))
        done

        if ! check_service; then
            log "ERROR: Unable to restart $SERVICE_NAME."
        fi
    else
        log "ERROR: Restart command failed."
    fi
fi


# Final report
echo ""
log "System monitoring completed."
echo "=========================================="

