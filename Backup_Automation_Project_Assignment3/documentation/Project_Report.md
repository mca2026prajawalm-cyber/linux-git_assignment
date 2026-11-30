# Project Report: Automated Backup and Rotation System Using Shell Scripting

---

## 1. Assignment Title

**Automated Backup and Rotation System Using Shell Scripting**  
*(Linux System Administration Practical Assignment)*

---

## 2. Student Introduction

- **Student Name:** `Prajwal Chandrakant Mali`
- **Program:** Master of Computer Applications (MCA)
- **Roll Number / PRN:** `150097926045`
- **Subject:** Linux System Administration / Shell Scripting



---

## 3. Project Objective

The objective of this project is to design, implement, test, and document an automated backup and rotation system using Bash shell scripting and standard Unix/Linux utilities. The system solves a common real-world administration problem: taking regular compressed backups without filling up disk space or requiring manual intervention.

Specifically, the project accomplishes four core goals:
1. Create date-stamped compressed `.tar.gz` archives of a specified project folder (`backup_YYYY-MM-DD.tar.gz`).
2. Schedule unattended weekly execution every Sunday at 2:00 AM via `cron`.
3. Enforce a safe retention policy that preserves only the latest 5 backups and deletes older archives automatically.
4. Notify the system administrator of backup success or failure using `mail` / `sendmail`, while logging all operations clearly.

---

## 4. Software and Hardware Requirements

### Software Requirements
- **Operating System:** Linux (Ubuntu/Debian/RHEL/CentOS) or macOS (tested on macOS 26.6 Darwin 25.6.0 `arm64`)
- **Shell:** GNU Bash (`3.2.57` on macOS; `4.x`/`5.x` on Linux)
- **Core Utilities:** `tar` (`bsdtar 3.5.3` on macOS / GNU `tar` on Linux), `gzip`, `date`, `mkdir`, `find`, `sort`, `head`, `tail`, `rm`
- **Task Scheduler:** `cron` / `crontab`
- **Mail Utilities:** `mail` / `mailx` or `sendmail` (with configured local MTA such as Postfix or `msmtp` for actual external email delivery)
- **Editor / Terminal:** VS Code, Terminal / zsh / bash

### Hardware Requirements
- **Processor:** 64-bit CPU (x86_64 or ARM64 / Apple Silicon)
- **RAM:** Minimum 2 GB (4 GB+ recommended)
- **Storage:** Sufficient free disk space for source project data plus at least 5 compressed archives and log files

---

## 5. Explanation of the Project Folder Structure

```text
Backup_Automation_Project/
├── backup_rotate.sh                 # Core Bash script containing all backup, verification,
│                                    # retention, logging, and notification functions.
├── backups/                         # Dedicated destination directory for production archives.
├── logs/
│   ├── backup.log                   # Timestamped activity and error log from backup_rotate.sh.
│   └── cron.log                     # Captured stdout/stderr output from scheduled cron runs.
├── sample_project/                  # Safe dummy project folder used for live backup testing.
│   ├── app.py
│   ├── config.json
│   └── src/helper.py
├── test_data/                       # Isolated test area so tests never touch real backups.
│   ├── source_demo/                 # Dummy source files used to generate test archives.
│   └── retention_test_backups/      # Contains 7+ dated archives for verifying rotation logic.
├── documentation/                   # Assignment documentation and testing evidence.
│   ├── Project_Report.md
│   ├── Installation_Guide.md
│   └── Testing_Report.md
└── README.md                        # Quick-reference overview and usage commands.
```

Separating `backups/`, `logs/`, `sample_project/`, `test_data/`, and `documentation/` keeps operational artifacts cleanly organized, makes permissions easy to manage, and prevents test runs from accidentally deleting real backups.

---

## 6. Explanation of `backup_rotate.sh`

`backup_rotate.sh` is organized into modular functions so each responsibility is easy to understand, test, and maintain:

- **`init_logging` & `log_message`**: Creates `logs/backup.log` if missing and writes `[YYYY-MM-DD HH:MM:SS] [LEVEL] message` lines to both the console (`stdout`/`stderr`) and the log file.
- **`parse_arguments`**: Supports default arguments (`sample_project/` -> `backups/`), custom CLI paths (`backup_rotate.sh <SOURCE_DIR> <BACKUP_DIR>`), `--retention-only <BACKUP_DIR>` for isolated retention testing, and `--help`.
- **`validate_source_directory`**: Confirms the source path exists, is a directory (`-d`), and is readable (`-r`), then resolves its absolute path.
- **`prepare_backup_directory`**: Creates the backup directory (`mkdir -p`) if needed, verifies write permissions (`-w`), and blocks dangerous targets such as `/`, `/etc`, `/usr`, `/Users`, or `$HOME`.
- **`create_backup_archive`**: Packages and compresses the source directory into `backup_YYYY-MM-DD.tar.gz` using `tar -czf`.
- **`verify_backup_archive`**: Confirms the archive exists (`-f`), is non-empty (`-s`), and passes structural decompression validation via `tar -tzf`.
- **`apply_retention_policy`**: Finds only matching `backup_YYYY-MM-DD.tar.gz` archives at depth 1, sorts chronologically, keeps the newest 5, and safely removes older ones.
- **`send_email_notification`**: Attempts delivery via `mail` or `sendmail`, captures exit status, and logs honestly without faking success if delivery fails or mail tools are missing.
- **Exit Codes**: Returns `0` on success and distinct non-zero codes (`1` invalid args, `2` source missing/unreadable, `3` destination error, `4` archive failure, `5` verification failure, `6` retention failure) so `cron` or monitoring scripts can detect exactly what failed.

---

## 7. Explanation of `tar` and `gzip`

Many beginners assume `.tar.gz` is a single compression tool, whereas it actually combines two classic Unix tools:

1. **`tar` (Tape Archive):** Bundles multiple files and nested directories (including permissions and folder structure) into a single `.tar` archive stream. By itself, `tar` does not compress data.
2. **`gzip` (GNU Zip):** Compresses a single data stream using the DEFLATE algorithm to reduce disk usage.

When we run:
```bash
tar -czf backup_2026-11-29.tar.gz -C /parent/dir project_folder
```
- `-c` creates a new archive.
- `-z` passes the archive stream through `gzip` for compression.
- `-f` specifies the output filename.
- `-C` changes into the parent directory first so the archive stores clean relative paths (`sample_project/app.py`) rather than full absolute machine paths.
- `COPYFILE_DISABLE=1` prevents macOS `bsdtar` from adding hidden `._*` AppleDouble metadata files; GNU `tar` on Linux safely ignores it.

To verify an archive without extracting it, we run:
```bash
tar -tzf backup_2026-11-29.tar.gz
```
where `-t` lists the contents, `-z` decompresses via `gzip`, and `-f` reads the archive file.

---

## 8. Explanation of Date-Based Backup Naming

The script generates the current date dynamically using:
```bash
CURRENT_DATE="$(date +%Y-%m-%d)"
BACKUP_FILENAME="backup_${CURRENT_DATE}.tar.gz"
```
This produces filenames like `backup_2026-11-29.tar.gz`.

**Why ISO-8601 (`YYYY-MM-DD`) format is essential:**
1. **Unambiguous:** Unlike `MM-DD-YYYY` or `DD-MM-YYYY`, year-first order is globally unambiguous.
2. **Chronological sorting:** Alphabetical sorting with `sort` automatically produces exact chronological order from oldest to newest (`2026-11-01` < `2026-11-05` < `2026-11-28`), which makes retention logic simple and reliable.
3. **Cross-platform:** `date +%Y-%m-%d` works identically on both macOS BSD `date` and Linux GNU `date`.

---

## 9. Explanation of `cron` Scheduling

`cron` is the standard Unix/Linux time-based job scheduler. User schedules are stored in a `crontab` file and follow a 5-field time specification:

```text
┌───────────── minute (0 - 59)
│ ┌───────────── hour (0 - 23)
│ │ ┌───────────── day of month (1 - 31)
│ │ │ ┌───────────── month (1 - 12)
│ │ │ │ ┌───────────── day of week (0 - 7, where 0 or 7 = Sunday)
│ │ │ │ │
0 2 * * 0   /Users/prajwal/Backup_Automation_Project/backup_rotate.sh ...
```

- `0` -> Minute `0` (top of the hour)
- `2` -> Hour `2` (2:00 AM in 24-hour format)
- `*` -> Every day of the month
- `*` -> Every month
- `0` -> Sunday (`0` = Sunday)

Combined, `0 2 * * 0` executes the backup script **every Sunday at 2:00 AM**, when system load is typically lowest.

**Best practices used in our cron entry:**
- **Absolute paths** for both the script and arguments, because `cron` runs with a minimal `PATH` and working directory.
- **Output redirection** (`>> .../logs/cron.log 2>&1`) so both standard output (`stdout`) and errors (`stderr`) are saved for auditing.

---

## 10. Explanation of the Retention Policy

Unlimited backups eventually exhaust server storage. Our retention policy keeps only the **5 newest valid backups** using a safe pipeline of `find`, `sort`, `head`, `tail`, and `rm`:

1. **Scoped discovery:**
   ```bash
   find "$BACKUP_DIR" -maxdepth 1 -type f -name 'backup_[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9].tar.gz' | sort
   ```
   - `-maxdepth 1` ensures subdirectories are never entered.
   - `-type f` targets regular files only.
   - The `-name` pattern strictly matches `backup_YYYY-MM-DD.tar.gz`, protecting unrelated files (like `important_notes.txt`) and source files.
2. **Count check:** If `total_count <= 5`, all backups are retained and nothing is deleted.
3. **Split older vs. newer:** When `total_count > 5` (e.g., 7 backups):
   - `delete_count = 7 - 5 = 2`
   - `head -n 2` selects the 2 oldest files to delete.
   - `tail -n 5` selects the 5 newest files to keep.
4. **Safe deletion:** Each older filename is re-validated against the backup pattern before executing `rm -f -- "$old_file"`, and both `RETAINED` and `DELETED` actions are logged.

---

## 11. Explanation of Email Notifications

Automated jobs run unattended, so administrators must be alerted when backups succeed or—more importantly—fail.

`send_email_notification` checks:
1. Whether `mail` is available (`command -v mail`), sending the subject and formatted body (Status, Date, Timestamp, Host, Source Dir, Backup File, Details) to `ADMIN_EMAIL`.
2. Otherwise, whether `sendmail` is available (`command -v sendmail` or `/usr/sbin/sendmail`), submitting an RFC-formatted message (`To:`, `Subject:`, body).
3. If neither tool is installed—or if the command returns a non-zero exit code—the script logs a `[WARN]` message with the exact exit code and error text.

**Important distinction:** On a local laptop without an external SMTP relay (such as a default macOS setup), `mail` may return exit code `0` by handing the message to the local `sendmail`/Postfix queue without delivering to a real external inbox. On a production Linux server configured with `postfix` or `msmtp`, the exact same command delivers mail to the administrator's inbox.

---

## 12. Testing Procedure and Actual Results

All core script behaviors were tested directly in Terminal on macOS 26.6 (`arm64`, Bash 3.2.57):

- **Syntax Validation (`bash -n`):** Passed with exit code `0`.
- **Full Backup & Verification:** Created `backups/backup_2026-11-29.tar.gz` (`526B`) from `sample_project/`, verified contents (`sample_project/app.py`, `sample_project/config.json`, `sample_project/src/helper.py`) with `tar -tzf`, exited `0`.
- **Missing Source Directory:** Passed a nonexistent source path; script logged `[ERROR] Source directory does not exist`, triggered a `FAILED` email alert attempt, did not create the unused destination folder, and exited with code `2`.
- **Retention Policy (7 Sample Backups + Unrelated File):** Created 7 dated `.tar.gz` files (`2026-11-01` through `2026-11-28`) plus `important_notes.txt` inside `test_data/retention_test_backups/`. Running `--retention-only` retained the newest 5 (`2026-11-10` to `2026-11-28`), deleted the oldest 2 (`2026-11-01` and `2026-11-05`), and preserved `important_notes.txt`.
- **Unsafe Destination Guard:** Passing `/Users/prajwal` as a retention target was blocked (`Unsafe backup directory refused`), returning exit code `3`.
- **Cron Command Simulation:** Executed the exact scheduled command with output redirected to `logs/cron.log`; completed with exit code `0`.
- **Email Notification Check:** Confirmed `/usr/bin/mail` and `/usr/sbin/sendmail` exist; `mail` returned exit code `0` (local queue submission), while external inbox delivery remains unconfigured on this laptop.

*(See [Testing_Report.md](Testing_Report.md) for full command transcripts and outputs.)*

---

## 13. Advantages of Automated Backups

- **Consistency & Reliability:** Backups run on schedule without human forgetfulness.
- **Disk Efficiency:** `gzip` compression and automatic 5-backup rotation prevent storage exhaustion.
- **Early Corruption Detection:** Built-in `tar -tzf` verification catches broken archives immediately.
- **Auditability:** Timestamped logs (`backup.log`, `cron.log`) provide a complete trail for troubleshooting.
- **Rapid Incident Visibility:** Email alerts inform administrators immediately if a source folder is missing or disk space runs out.

---

## 14. Conclusion

The Automated Backup and Rotation System was successfully implemented and tested using Bash shell scripting on macOS. The system creates date-based compressed backups, verifies archive integrity, maintains a maximum of five backups, and records operations in log files.

The weekly Sunday 2:00 AM cron schedule has been installed and verified using `crontab -l`. Actual scheduled execution remains pending. Email notification commands successfully submitted messages to the local mail system; external Gmail delivery has not yet been verified because SMTP configuration is not complete.

The project demonstrates practical knowledge of shell scripting, file compression, automation, cron scheduling, retention management, error handling, and system administration.


## Screenshots

### Screenshot 1
![screenshot_1](screenshots/screenshot_1)

### Screenshot 2
![screenshot_2](screenshots/screenshot_2)