# Testing Report: Automated Backup and Rotation System

- **Test Environment:** macOS `26.6` (`Darwin 25.6.0`, `arm64`), GNU `bash 3.2.57(1)-release`, `bsdtar 3.5.3`, Apple `gzip 479`
- **Project Path:** `/Users/prajwal/Backup_Automation_Project`
- **Test Date:** `2026-11-29`

All test results recorded below reflect **actual commands executed** in this workspace. No test outputs have been fabricated.

---

## Test Summary Table

| ID | Test Case Name | Result | Exit Code |
|---|---|---|---|
| T0 | Bash Syntax & Help Check | **PASS** | `0` |
| T1 | Existing Source Directory & Backup Creation | **PASS** | `0` |
| T2 | Archive Naming (`backup_YYYY-MM-DD.tar.gz`) & Integrity (`tar -tzf`) | **PASS** | `0` |
| T3 | Missing Source Directory Error Handling | **PASS** | `2` |
| T4 | Retention Policy with 7 Dated Backups + Unrelated File Guard | **PASS** | `0` |
| T5 | Unsafe Destination Directory Guard (`/Users/prajwal`) | **PASS** | `3` |
| T6 | Cron Command Immediate Simulation (`logs/cron.log`) | **PASS** | `0` |
| T7 | Crontab Installation (`crontab -l`) | **PENDING USER APPROVAL** | — |
| T8 | Email Notification Behavior (`mail` / `sendmail`) | **PARTIAL / VERIFIED LOCALLY** | `0` (local submit) |

---

## Detailed Test Cases

### T0: Bash Syntax Validation (`bash -n`)
- **Command:**
  ```bash
  chmod +x /Users/prajwal/Backup_Automation_Project/backup_rotate.sh
  bash -n /Users/prajwal/Backup_Automation_Project/backup_rotate.sh
  ```
- **Expected Result:** Exit code `0` with no syntax errors (confirming Bash 3.2 compatibility).
- **Actual Result:**
  ```text
  Syntax OK
  ```
- **Status:** **PASS**

---

### T1 & T2: Directory Validation, Backup Creation & `tar -tzf` Verification
- **Commands:**
  ```bash
  /Users/prajwal/Backup_Automation_Project/backup_rotate.sh
  ls -lh /Users/prajwal/Backup_Automation_Project/backups
  tar -tzf /Users/prajwal/Backup_Automation_Project/backups/backup_2026-11-29.tar.gz
  ```
- **Expected Result:**
  - Source `sample_project` and destination `backups` validated.
  - Archive created as `backup_2026-11-29.tar.gz`.
  - `tar -tzf` lists expected project files without errors.
  - Fewer than 5 backups triggers no deletion.
- **Actual Result:**
  ```text
  [2026-11-29 20:48:21] [INFO] Validated source directory: /Users/prajwal/Backup_Automation_Project/sample_project
  [2026-11-29 20:48:21] [INFO] Validated backup destination: /Users/prajwal/Backup_Automation_Project/backups
  [2026-11-29 20:48:21] [INFO] Starting compressed backup of '/Users/prajwal/Backup_Automation_Project/sample_project' -> '/Users/prajwal/Backup_Automation_Project/backups/backup_2026-11-29.tar.gz'
  [2026-11-29 20:48:21] [INFO] Archive created successfully: /Users/prajwal/Backup_Automation_Project/backups/backup_2026-11-29.tar.gz
  [2026-11-29 20:48:21] [INFO] Archive verified with 'tar -tzf': backup_2026-11-29.tar.gz (size: 526B)
  [2026-11-29 20:48:21] [INFO] Total backups (1) <= retention limit (5). No backups deleted.
  [2026-11-29 20:48:21] [INFO] RETAINED: backup_2026-11-29.tar.gz

  -rw-r--r--  1 prajwal  staff   526B 29 Nov 20:48 backup_2026-11-29.tar.gz

  sample_project/
  sample_project/config.json
  sample_project/app.py
  sample_project/src/
  sample_project/src/helper.py
  ```
- **Status:** **PASS**

---

### T3: Missing Source Directory Error Handling
- **Command:**
  ```bash
  /Users/prajwal/Backup_Automation_Project/backup_rotate.sh \
    /Users/prajwal/Backup_Automation_Project/nonexistent_dir \
    /Users/prajwal/Backup_Automation_Project/test_data/should_not_exist
  ```
- **Expected Result:** Script logs an error, triggers a `FAILED` email alert, does not create `should_not_exist`, and exits with code `2`.
- **Actual Result:**
  ```text
  [2026-11-29 20:48:23] [INFO] === Backup & Rotation Job Started ===
  [2026-11-29 20:48:23] [ERROR] Source directory does not exist: /Users/prajwal/Backup_Automation_Project/nonexistent_dir
  [2026-11-29 20:48:24] [INFO] Email command ('mail') submitted notification to admin@example.com (exit code 0). Note: actual inbox delivery depends on local MTA/SMTP configuration.
  Nonexistent source exit code: 2
  ls: /Users/prajwal/Backup_Automation_Project/test_data/should_not_exist: No such file or directory
  ```
- **Status:** **PASS**

---

### T4: Retention Policy Test (7 Sample Backups + Unrelated File)
- **Commands:**
  ```bash
  for d in 2026-11-01 2026-11-05 2026-11-10 2026-11-15 2026-11-20 2026-11-25 2026-11-28; do
    COPYFILE_DISABLE=1 tar -czf "/Users/prajwal/Backup_Automation_Project/test_data/retention_test_backups/backup_${d}.tar.gz" -C /Users/prajwal/Backup_Automation_Project/test_data source_demo
  done
  echo "Do not delete this unrelated file" > /Users/prajwal/Backup_Automation_Project/test_data/retention_test_backups/important_notes.txt

  /Users/prajwal/Backup_Automation_Project/backup_rotate.sh --retention-only \
    /Users/prajwal/Backup_Automation_Project/test_data/retention_test_backups

  ls -1 /Users/prajwal/Backup_Automation_Project/test_data/retention_test_backups
  ```
- **Expected Result:**
  - Latest 5 backups (`2026-11-10` through `2026-11-28`) retained.
  - Oldest 2 backups (`2026-11-01`, `2026-11-05`) deleted.
  - Unrelated file `important_notes.txt` untouched.
  - Real `backups/` folder untouched.
- **Actual Result:**
  ```text
  [2026-11-29 20:48:48] [INFO] Found 7 matching backup archive(s).
  [2026-11-29 20:48:48] [INFO] RETAINED: backup_2026-11-10.tar.gz
  [2026-11-29 20:48:48] [INFO] RETAINED: backup_2026-11-15.tar.gz
  [2026-11-29 20:48:48] [INFO] RETAINED: backup_2026-11-20.tar.gz
  [2026-11-29 20:48:48] [INFO] RETAINED: backup_2026-11-25.tar.gz
  [2026-11-29 20:48:48] [INFO] RETAINED: backup_2026-11-28.tar.gz
  [2026-11-29 20:48:48] [INFO] DELETED : backup_2026-11-01.tar.gz
  [2026-11-29 20:48:48] [INFO] DELETED : backup_2026-11-05.tar.gz

  After retention (ls -1):
  backup_2026-11-10.tar.gz
  backup_2026-11-15.tar.gz
  backup_2026-11-20.tar.gz
  backup_2026-11-25.tar.gz
  backup_2026-11-28.tar.gz
  important_notes.txt
  ```
- **Status:** **PASS**

---

### T5: Unsafe Destination Directory Guard
- **Command:**
  ```bash
  /Users/prajwal/Backup_Automation_Project/backup_rotate.sh --retention-only /Users/prajwal
  ```
- **Expected Result:** Script refuses `$HOME` (`/Users/prajwal`) and exits with code `3`.
- **Actual Result:**
  ```text
  [2026-11-29 20:48:49] [ERROR] Unsafe backup directory refused: /Users/prajwal
  Unsafe dest exit code: 3
  ```
- **Status:** **PASS**

---

### T6 & T7: Cron Command Simulation & Crontab Verification
- **Command Tested (Immediate Safe Simulation):**
  ```bash
  /Users/prajwal/Backup_Automation_Project/backup_rotate.sh \
    /Users/prajwal/Backup_Automation_Project/sample_project \
    /Users/prajwal/Backup_Automation_Project/backups \
    >> /Users/prajwal/Backup_Automation_Project/logs/cron.log 2>&1
  ```
- **Actual Result:** Completed with exit code `0`, and full timestamped output was written to `logs/cron.log`.
- **Crontab Status:** Not yet added to your live `crontab` (awaiting user confirmation; also `crontab` access is restricted inside the tool sandbox and should be applied in your macOS Terminal).

---

### T8: Email Notification Verification
- **Observed Mail Binaries:** `/usr/bin/mail` and `/usr/sbin/sendmail` are present on macOS.
- **Actual Result:** During both success (T1) and failure (T3) runs, `mail` exited with `0` and accepted the message locally (`Email command ('mail') submitted notification to admin@example.com (exit code 0). Note: actual inbox delivery depends on local MTA/SMTP configuration.`).
- **Honest Limitation:** External SMTP relay is **not** configured on this laptop, so inbox delivery to an external address has **not** occurred and is not claimed.

---

## Submission Screenshot Checklist (Capture in Your Terminal)

Replace each placeholder below with your actual macOS/Linux Terminal screenshot before submitting:

1. **Screenshot 1 — Project Directory Structure:**  
   Run: `find /Users/prajwal/Backup_Automation_Project | sort`  
   `[Insert Screenshot 1 Here]`

2. **Screenshot 2 — `backup_rotate.sh` Source Code:**  
   Run: `nl -ba /Users/prajwal/Backup_Automation_Project/backup_rotate.sh | sed -n '1,90p'` (or open in VS Code)  
   `[Insert Screenshot 2 Here]`

3. **Screenshot 3 — Successful Backup Execution:**  
   Run: `/Users/prajwal/Backup_Automation_Project/backup_rotate.sh`  
   `[Insert Screenshot 3 Here]`

4. **Screenshot 4 — Generated `.tar.gz` Backup File:**  
   Run: `ls -lh /Users/prajwal/Backup_Automation_Project/backups`  
   `[Insert Screenshot 4 Here]`

5. **Screenshot 5 — Archive Verification Using `tar -tzf`:**  
   Run: `tar -tzf /Users/prajwal/Backup_Automation_Project/backups/backup_$(date +%Y-%m-%d).tar.gz`  
   `[Insert Screenshot 5 Here]`

6. **Screenshot 6 — Retention Testing (7 Backups -> 5 Remaining):**  
   Run: `ls -1 /Users/prajwal/Backup_Automation_Project/test_data/retention_test_backups` (before and after `--retention-only`)  
   `[Insert Screenshot 6 Here]`

7. **Screenshot 7 — Crontab Entry Using `crontab -l`:**  
   Run: `crontab -l` *(after adding the `0 2 * * 0` line in your Terminal)*  
   `[Insert Screenshot 7 Here]`

8. **Screenshot 8 — Cron Execution Log:**  
   Run: `cat /Users/prajwal/Backup_Automation_Project/logs/cron.log`  
   `[Insert Screenshot 8 Here]`

9. **Screenshot 9 — Email Notification Test / Configuration Status:**  
   Run: `command -v mail sendmail && grep -i "Email" /Users/prajwal/Backup_Automation_Project/logs/backup.log | tail -n 5`  
   `[Insert Screenshot 9 Here]`
