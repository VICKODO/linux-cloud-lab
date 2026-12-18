# Linux Cloud Lab: Flask on AWS EC2 with nginx, systemd, cron and S3 backups

A hands-on project where I built and ran a small production-style web server on AWS, from launching the instance to automated monitoring and backups.

## Architecture

```
                 Internet
                    |
          Security Group (SSH 22: my IP only, HTTP 80: anyone)
                    |
    +---------------------------------------------+
    |  EC2 - Amazon Linux 2023 (eu-north-1)        |
    |                                             |
    |  nginx :80  --reverse proxy-->  Gunicorn :5000 (127.0.0.1 only)
    |                                   |         |
    |                                 Flask app   |
    |                                             |
    |  systemd  : keeps nginx + the app running   |
    |  cron     : health check, log cleanup, backup
    +---------------------------------------------+
                    |
          IAM role (least privilege)
                    |
              S3 bucket (daily backups)
```

## What it does

| Component | What it does |
|---|---|
| **nginx** | Receives web traffic on port 80 and forwards it to the app (reverse proxy) |
| **Gunicorn + Flask** | Serves the app on `127.0.0.1:5000`, so it is not reachable directly from outside |
| **systemd** | Starts the app on boot and restarts it automatically if it crashes (`Restart=always`) |
| **healthcheck.sh** | Calls `/health` every 5 minutes and logs OK/FAIL with the HTTP status code |
| **logcleanup.sh** | Runs nightly: deletes logs older than 7 days and trims the health check log |
| **backup.sh** | Runs nightly: archives the app, scripts and configs and uploads them to S3 |
| **IAM role** | Gives the instance S3 access to one bucket only, with no access keys stored on the server |

## Repository layout

```
app/app.py                      Flask application
config/nginx/flaskapp.conf      nginx reverse proxy config
config/systemd/flaskapp.service systemd unit for the app
scripts/healthcheck.sh          Health check (cron, every 5 min)
scripts/logcleanup.sh           Log cleanup (cron, 02:00 daily)
scripts/backup.sh               Backup to S3 (cron, 03:00 daily)
scripts/crontab.txt             The cron schedule
config/iam/s3-backup-policy.json  Least-privilege IAM policy
```

## Cron schedule

```
*/5 * * * * /home/ec2-user/scripts/healthcheck.sh
0 2 * * *   /home/ec2-user/scripts/logcleanup.sh
0 3 * * *   /home/ec2-user/scripts/backup.sh
```

## How I tested it

- **Self-healing:** killed Gunicorn with `pkill`; systemd restarted it within seconds.
- **Health check:** stopped the app on purpose; the log showed `FAIL ... 502`, then `OK ... 200` after starting it again.
- **Overnight run:** 264 consecutive OK checks, and the 02:00 cleanup ran on schedule.
- **Backup and restore:** downloaded the archive from S3 and listed its contents with `tar -tzf` to confirm every file was there.

## Troubleshooting story: the 404 that wasn't the app

The health check kept returning **404**, even while the app was stopped (which should give 502). That told me the request was not reaching my proxy config at all.

**Cause:** `localhost` resolved to the IPv6 address `::1`. My server block only had `listen 80;` (IPv4), so nginx picked its default server for the IPv6 connection, which has no `/health` route.

**Fix:** added `listen [::]:80;`. nginx chooses a server block by the address and port first and by `server_name` second, so an IPv6 request never reaches an IPv4-only block.

Other issues I worked through:
- SSH `Permission denied`: Amazon Linux uses `ec2-user`, not `ubuntu`.
- SSH timeout: my home IP had changed, so I updated the security group rule.
- Key file rejected: fixed with `chmod 400` and by keeping the key inside WSL.

## Rebuild steps (summary)

```bash
sudo dnf install -y nginx python3-pip cronie
sudo mkdir -p /opt/flaskapp && sudo chown ec2-user:ec2-user /opt/flaskapp
python3 -m venv /opt/flaskapp/venv
/opt/flaskapp/venv/bin/pip install flask gunicorn
cp app/app.py /opt/flaskapp/
sudo cp config/systemd/flaskapp.service /etc/systemd/system/
sudo cp config/nginx/flaskapp.conf /etc/nginx/conf.d/
sudo systemctl daemon-reload
sudo systemctl enable --now flaskapp nginx crond
crontab scripts/crontab.txt
```

## Skills shown

Linux administration (systemd, cron, permissions, logs) · nginx reverse proxy · Bash scripting · AWS EC2, security groups, IAM roles, S3 · Troubleshooting with HTTP status codes

## Next steps

- Recreate the infrastructure with **Terraform**
- Deploy changes automatically with **GitHub Actions**
- Add HTTPS with Let's Encrypt
