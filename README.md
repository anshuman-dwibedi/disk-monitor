# 📦 Disk Monitor (Bash)

![Bash](https://img.shields.io/badge/language-bash-green)  
![Platform](https://img.shields.io/badge/platform-linux-blue)  
![License](https://img.shields.io/badge/license-MIT-lightgrey)  
![Status](https://img.shields.io/badge/status-production--ready-brightgreen)  
![PRs Welcome](https://img.shields.io/badge/PRs-welcome-orange)

A **lightweight disk usage monitoring tool** written in Bash that:

- Logs all mounted filesystems with timestamps  
- Triggers a **Discord webhook alert** when disk usage exceeds a defined threshold  
- Marks failures in logs and exits non-zero if any disk is over threshold  

---

## 💡 Why This Project?

This project was created to provide a **simple, reliable way to monitor disk usage** without relying on complex monitoring tools.  

Key benefits:  

- Monitor system resources using native Linux tools  
- Logs all mounts with timestamps for easy tracking  
- Sends automated Discord alerts for high disk usage  
- Designed for personal servers or small-scale automation  
- Demonstrates production-ready Bash scripting techniques  

---

## 🏗️ Architecture

```text
User Input (-t threshold, -l logfile)
        ↓
  Bash Script with error handling
        ↓
   Parse `df -P` output for usage & mount points
        ↓
 Compare usage vs THRESHOLD
        ↓
     Logging to file
        ↓
   Trigger Discord webhook if over threshold
        ↓
   Exit code 0/1 depending on failures
````

* Logs and alerts are independent — webhook failures are **non-fatal**
* Script exits `1` if any disk exceeds the threshold

---

## 🚀 Features

* ✅ Accepts command-line args: `-t` for threshold, `-l` for log file
* ✅ Input validation for threshold (1–100) and logfile existence
* ✅ Structured logging with timestamps and failure marks
* ✅ Discord alerts for threshold breaches
* ✅ Uses `set -euo pipefail` for robust error handling
* ✅ Simple, cron-friendly design

---

## ⚙️ Configuration

### 1. Environment variables

Optional `.env` file:

```text
THRESHOLD=80
LOGFILE=/path/to/disk.log
WEBHOOK_URL=https://discord.com/api/webhooks/XXXX
```

### 2. Command-line arguments

| Flag | Description                   |
| ---- | ----------------------------- |
| -t   | Disk usage threshold (1–100%) |
| -l   | Log file path                 |

**Notes:**

* Threshold can come from `.env` or `-t` flag
* Log file will be created if it doesn’t exist

---

## Usage

```bash
./disk-monitor.sh -t 80 -l /var/log/disk-monitor.log
```

* Exits with `0` if all disks are within threshold
* Exits with `1` if any disk exceeds threshold

---

## Logging

Logs are saved in the following format:

```text
[DD-MM-YYYY HH:MM:SS.mmm] <Mount> is at <Usage>% [Failure if over threshold]
```

Example:

```text
[29-03-2026 15:33:12.571] / is at 85% [Failure]
[29-03-2026 15:33:12.592] /home is at 40%
```

---

## Discord Alert Payload (Structure)

When a disk exceeds the threshold, the script sends a **message payload** to Discord:

```text
🚨 **Disk Alert!**
Hostname: **<public_hostname_or_ip>**
Mount: <mount_point>
Usage: **<current_usage>%**
Threshold: <threshold_value>%
```

* `Hostname` → fetched using `dig` for public IP
* `Mount` → the filesystem being monitored
* `Usage` → current disk usage percentage
* `Threshold` → value from `.env` or `-t` argument

> Alerts are **non-fatal** if the webhook fails; logging still occurs

---

## Exit Codes

| Code | Meaning                              |
| ---- | ------------------------------------ |
| 0    | All disks within threshold           |
| 1    | At least one disk exceeded threshold |

---

## Automation (Cron Example)

Run every 5 minutes:

```bash
*/5 * * * * /path/to/disk-monitor.sh -t 80 -l /var/log/disk-monitor.log >> /var/log/disk-monitor-cron.log 2>&1
```

---

## Project Structure

```text
disk-monitor/
├── disk-monitor.sh
├── README.md
├── .env.example
├── .gitignore
└── assets/
    └── webhook.png
```

---

## 📄 License

MIT License

