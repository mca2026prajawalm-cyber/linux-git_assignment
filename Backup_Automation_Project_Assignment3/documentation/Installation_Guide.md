# Installation & Usage Guide

This guide explains how to configure, test, schedule, and run the **Automated Backup and Rotation System** from Terminal on **Linux** and **macOS**.

---

## 1. Prerequisites

### On Linux (Ubuntu / Debian example)
```bash
sudo apt update
sudo apt install -y bash tar gzip cron mailutils
```
*(Optional for real external email delivery: configure `postfix` as an Internet Site/Satellite relay or install `msmtp`.)*

### On macOS
All required CLI tools (`bash`, `tar`, `gzip`, `date`, `find`, `sort`, `head`, `tail`, `rm`, `crontab`, `mail`, `sendmail`) are pre-installed on macOS.
> **Note:** On macOS, `cron` is disabled by default for accessing protected folders (`Documents`, `Desktop`, `Downloads`) unless **Full Disk Access** is granted to `/usr/sbin/cron` in **System Settings -> Privacy & Security -> Full Disk Access**. Keeping the project in `/Users/prajwal/Backup_Automation_Project` avoids protected folder issues during local testing.

---

## 2. Project Setup & Permissions

Navigate to the project directory and make `backup_rotate.sh` executable:

```bash
cd /Users/prajwal/Backup_Automation_Project
chmod +x backup_rotate.sh
```

Verify syntax without executing the script:

```bash
bash -n backup_rotate.sh
```

---

## 3. Configuration Variables

Open `backup_rotate.sh` in VS Code or `nano` and review the configuration section at the top:

```bash
DEFAULT_SOURCE_DIR="${SCRIPT_DIR}/sample_project"
DEFAULT_BACKUP_DIR="${SCRIPT_DIR}/backups"
RETENTION_COUNT=5
ADMIN_EMAIL="admin@example.com"
```

- Change `ADMIN_EMAIL` to your administrator email address.
- Optionally change `DEFAULT_SOURCE_DIR` to your target project folder, or pass custom directories as command-line arguments.

---

## 4. Running Backups Manually

### Option A: Default Backup (`sample_project/` -> `backups/`)
```bash
/Users/prajwal/Backup_Automation_Project/backup_rotate.sh
```

### Option B: Custom Source and Destination Directories
```bash
/Users/prajwal/Backup_Automation_Project/backup_rotate.sh /path/to/my_project /path/to/my_backups
```

### Option C: Inspecting Logs and Verifying Archives
```bash
# View execution log
cat /Users/prajwal/Backup_Automation_Project/logs/backup.log

# List backup files
ls -lh /Users/prajwal/Backup_Automation_Project/backups

# Verify archive contents
tar -tzf /Users/prajwal/Backup_Automation_Project/backups/backup_$(date +%Y-%m-%d).tar.gz
```

---

## 5. Testing the Retention Policy Safely

Never test deletion logic on real backups. Use the dedicated `test_data/retention_test_backups` directory:

```bash
# 1. Create 7 dated sample archives
for d in 2026-11-01 2026-11-05 2026-11-10 2026-11-15 2026-11-20 2026-11-25 2026-11-28; do
  COPYFILE_DISABLE=1 tar -czf "/Users/prajwal/Backup_Automation_Project/test_data/retention_test_backups/backup_${d}.tar.gz" -C /Users/prajwal/Backup_Automation_Project/test_data source_demo
done

# 2. Run retention-only mode
/Users/prajwal/Backup_Automation_Project/backup_rotate.sh --retention-only /Users/prajwal/Backup_Automation_Project/test_data/retention_test_backups

# 3. Verify only the newest 5 remain
ls -1 /Users/prajwal/Backup_Automation_Project/test_data/retention_test_backups
```

---

## 6. Configuring Automated Weekly `cron` Scheduling (Sunday 2:00 AM)

### Cron Expression Breakdown
```text
0 2 * * 0
│ │ │ │ └── Day of week: 0 (Sunday)
│ │ │ └──── Month: * (every month)
│ │ └────── Day of month: * (every day of month)
│ └──────── Hour: 2 (2:00 AM)
└────────── Minute: 0
```

### Step-by-Step Installation
1. Open your user crontab:
   ```bash
   crontab -e
   ```
2. Add this single line (using **absolute paths** and redirecting both `stdout` and `stderr` to `logs/cron.log`):
   ```cron
   0 2 * * 0 /Users/prajwal/Backup_Automation_Project/backup_rotate.sh /Users/prajwal/Backup_Automation_Project/sample_project /Users/prajwal/Backup_Automation_Project/backups >> /Users/prajwal/Backup_Automation_Project/logs/cron.log 2>&1
   ```
3. Save and exit (`:wq` in `vim`, or `Ctrl+O`, `Enter`, `Ctrl+X` in `nano`).
4. Verify the installed job:
   ```bash
   crontab -l
   ```

### Testing Without Waiting Until Sunday
Run the exact same command manually in Terminal:
```bash
/Users/prajwal/Backup_Automation_Project/backup_rotate.sh /Users/prajwal/Backup_Automation_Project/sample_project /Users/prajwal/Backup_Automation_Project/backups >> /Users/prajwal/Backup_Automation_Project/logs/cron.log 2>&1
cat /Users/prajwal/Backup_Automation_Project/logs/cron.log
```
*(To test actual `cron` execution on Linux or macOS, you can temporarily set the schedule to 2 minutes from now—e.g. `MM HH * * *`—confirm `logs/cron.log` updates, and then change it back to `0 2 * * 0`.)*

---

## 7. Email Notification Notes (`mail` / `sendmail`)

- **On Linux:** Installing `mailutils` + configuring `postfix` (or `msmtp` symlinked as `sendmail`) enables real SMTP delivery to Gmail/corporate email addresses.
- **On macOS:** `/usr/bin/mail` and `/usr/sbin/sendmail` exist out of the box, so `backup_rotate.sh` submits messages locally with exit code `0`, but external delivery requires configuring `/etc/postfix/main.cf` with an SMTP relay (for example, Gmail App Password or university SMTP). Without an SMTP relay, `backup_rotate.sh` accurately notes that local command submission succeeded while external delivery depends on MTA configuration.
