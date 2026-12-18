#!/bin/bash
# Backup: archives the app + configs and uploads to S3

BUCKET="victor-linux-lab-backups-2026"
TIME=$(date '+%Y-%m-%d_%H-%M-%S')
FILE="/tmp/backup-$TIME.tar.gz"
LOG="$HOME/logs/backup.log"

# Create the archive (skip the venv - it can be rebuilt with pip)
tar -czf "$FILE" -C / \
    --exclude=opt/flaskapp/venv --exclude=__pycache__ \
    opt/flaskapp \
    home/ec2-user/scripts \
    etc/nginx/conf.d/flaskapp.conf \
    etc/systemd/system/flaskapp.service 2>/dev/null

# Upload to S3, log the result, delete the local copy
if aws s3 cp "$FILE" "s3://$BUCKET/backups/" --only-show-errors; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') OK - uploaded $(basename "$FILE") ($(du -h "$FILE" | cut -f1))" >> "$LOG"
else
    echo "$(date '+%Y-%m-%d %H:%M:%S') FAIL - upload of $(basename "$FILE") failed" >> "$LOG"
fi
rm -f "$FILE"
