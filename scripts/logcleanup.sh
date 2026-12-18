#!/bin/bash
# Log cleanup: removes old logs and trims large ones

LOG_DIR="$HOME/logs"
DAYS=7
MAX_LINES=1000
REPORT="$LOG_DIR/cleanup.log"
TIME=$(date '+%Y-%m-%d %H:%M:%S')

# 1. Delete .log files older than $DAYS days (keep the cleanup report itself)
DELETED=$(find "$LOG_DIR" -name "*.log" ! -name "cleanup.log" -type f -mtime +$DAYS -print -delete | wc -l)

# 2. Trim healthcheck.log to the last $MAX_LINES lines
HC="$LOG_DIR/healthcheck.log"
if [ -f "$HC" ] && [ "$(wc -l < "$HC")" -gt "$MAX_LINES" ]; then
    tail -n "$MAX_LINES" "$HC" > "$HC.tmp" && mv "$HC.tmp" "$HC"
    TRIMMED="yes"
else
    TRIMMED="no"
fi

echo "$TIME cleanup ran - deleted $DELETED old file(s), trimmed healthcheck.log: $TRIMMED" >> "$REPORT"
