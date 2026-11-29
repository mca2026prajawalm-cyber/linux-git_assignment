# Automated Backup and Rotation System Using Shell Scripting

A complete, beginner-friendly **Linux System Administration** project built with Bash shell scripting. It automates compressed project backups (`backup_YYYY-MM-DD.tar.gz`), verifies archive integrity, enforces a 5-backup retention policy, logs every action, supports Sunday 2:00 AM scheduling via `cron`, and sends status notifications via `mail` / `sendmail`.

Designed to run portably on **Linux (Bash 4/5 + GNU tools)** and **macOS (Bash 3.2 + BSD tools)**.

---

## Project Folder Structure

```text
Backup_Automation_Project/
├── backup_rotate.sh                 # Main automation script (backup, verify, rotate, notify)
├── backups/                         # Stored date-stamped .tar.gz backup archives
├── logs/
│   ├── backup.log                   # Script execution log
│   └── cron.log                     # Cron stdout/stderr output log
├── sample_project/                  # Safe sample project directory for live backup demos
│   ├── app.py
│   ├── config.json
│   └── src/
│       └── helper.py
├── test_data/                       # Isolated test environment (never mixed with real backups)
│   ├── source_demo/
│   └── retention_test_backups/
├── documentation/
│   ├── Project_Report.md            # Full 14-section MCA assignment report
│   ├── Installation_Guide.md        # Step-by-step setup for Linux & macOS
│   └── Testing_Report.md            # Executed test cases, real outputs & screenshot checklist
└── README.md                        # Project overview and quick start
```

---

## Quick Start

### 1. Make the Script Executable
```bash
chmod +x /Users/prajwal/Backup_Automation_Project/backup_rotate.sh
```

### 2. Run a Default Backup (`sample_project/` -> `backups/`)
```bash
/Users/prajwal/Backup_Automation_Project/backup_rotate.sh
```

### 3. Back Up Any Custom Directory
```bash
/Users/prajwal/Backup_Automation_Project/backup_rotate.sh /path/to/source_project /path/to/backup_dest
```

### 4. Verify Generated Archive Contents
```bash
tar -tzf /Users/prajwal/Backup_Automation_Project/backups/backup_$(date +%Y-%m-%d).tar.gz
```

### 5. Test Retention Policy Safely (Isolated Directory)
```bash
/Users/prajwal/Backup_Automation_Project/backup_rotate.sh --retention-only /Users/prajwal/Backup_Automation_Project/test_data/retention_test_backups
```

---

## Scheduled Automation (Sunday at 2:00 AM)

Required `cron` entry:

```cron
0 2 * * 0 /Users/prajwal/Backup_Automation_Project/backup_rotate.sh /Users/prajwal/Backup_Automation_Project/sample_project /Users/prajwal/Backup_Automation_Project/backups >> /Users/prajwal/Backup_Automation_Project/logs/cron.log 2>&1
```

See [Installation_Guide.md](documentation/Installation_Guide.md) for instructions on installing and verifying this entry with `crontab -e` and `crontab -l`.

---

## Documentation Index

- [Project Report](documentation/Project_Report.md) — Complete 14-section assignment report and interview-ready technical explanations.
- [Installation Guide](documentation/Installation_Guide.md) — Terminal setup, cron scheduling, and Linux/macOS mail configuration.
- [Testing Report](documentation/Testing_Report.md) — Actual test commands, observed outputs, pass/fail status, and the 9-screenshot submission checklist.

---

## Submission Screenshot Checklist

1. Project directory structure (`ls -la` / `find` / `tree`).
2. `backup_rotate.sh` source code.
3. Successful backup execution output.
4. Generated `backup_YYYY-MM-DD.tar.gz` file in `backups/`.
5. Archive verification output using `tar -tzf`.
6. Retention testing showing 7 backups reduced to the newest 5.
7. Installed crontab entry shown via `crontab -l`.
8. Cron execution log (`logs/cron.log`).
9. Email notification log / `mail` or `sendmail` status check.


### Screenshot 1
![screenshot_1](screenshots/screenshot_1)