#!/bin/bash
# Health check: calls the app's /health endpoint and logs the result

URL="http://localhost/health"
LOG="$HOME/logs/healthcheck.log"
TIME=$(date '+%Y-%m-%d %H:%M:%S')

STATUS=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$URL")

if [ "$STATUS" = "200" ]; then
    echo "$TIME OK - $URL returned $STATUS" >> "$LOG"
else
    echo "$TIME FAIL - $URL returned $STATUS" >> "$LOG"
fi
