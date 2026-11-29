# Linux System Monitoring Shell Script

## Project Overview

This project is a Bash shell script named `system_report.sh` that monitors basic system information, disk usage, and service status.

The script generates a system monitoring report and saves the output in a log file named `system_report.log`.

## Objectives

- Display the current date and time.
- Display currently logged-in users.
- Monitor system load.
- Check disk usage and alert when a partition exceeds 80%.
- Check whether a specified service is running.
- Attempt to restart the service if it is not running.
- Record monitoring activities in a log file.

## Technologies and Commands Used

- **Operating System:** macOS / Unix-like environment
- **Scripting Language:** Bash
- **Tools:** Terminal, VS Code
- **Commands:** `date`, `who`, `uptime`, `df`, `awk`, `pgrep`, `brew services`, `tee`

## Project Structure

```text
Linux_System_Monitoring/
│
├── system_report.sh
├── system_report.log
└── README.md
```

## How to Run the Project

### Step 1: Open the project directory

```bash
cd ~/Documents/Linux_System_Monitoring
```

### Step 2: Give execution permission

```bash
chmod +x system_report.sh
```

### Step 3: Check script syntax

```bash
bash -n system_report.sh
```

If no error appears, the syntax check is successful.

### Step 4: Execute the script

```bash
./system_report.sh 2>&1 | tee -a system_report.log
```

To check a different service, pass its name as an argument:

```bash
./system_report.sh nginx
```

## Features

### 1. System Information
Displays the current date and time, logged-in users, and system uptime/load.

### 2. Disk Usage Monitoring
Uses `df -h` to display disk usage and checks whether any monitored partition exceeds the configured 80% threshold.

### 3. Service Monitoring
Checks the specified service. If it is not running, the script attempts to restart it and verifies the result.

### 4. Logging
Saves the script's output to `system_report.log` using the `tee` command.

## Important Notes

- The default service is `nginx`.
- The disk usage alert threshold is 80%.
- On macOS, the service check uses Homebrew services.
- On Linux systems, the script uses process checking and `systemctl` for service management.
- Restarting a Linux service may require administrator privileges.
- The script should be tested in the operating system for which it is intended.

## Expected Output

The monitoring report includes:
- Date and time
- Logged-in users
- System load
- Disk usage information
- Disk usage alerts, if applicable
- Service status and restart result
- Monitoring completion message

## Assignment Deliverables

1. `system_report.sh` – Main Bash script.
2. `system_report.log` – Sample monitoring output.
3. `README.md` – Project documentation.
4. `Screenshots/` – Screenshots showing execution and verification.

## Conclusion

This project demonstrates practical knowledge of Bash scripting, system monitoring, conditional statements, loops, command execution, disk usage analysis, service management, and logging.

## Screenshots
![screenshot1](screenshots/screenshot1.png)

![screenshot1](screenshots/screenshot2.png)

![screenshot1](screenshots/screenshot3.png)

![screenshot1](screenshots/screenshot4.png)