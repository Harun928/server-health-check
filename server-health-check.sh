#!/usr/bin/env bash
# Read-only VPS health report: host, load, memory, disk, failed services,
# listening ports, pending updates and recent SSH failures.
#
# Usage:
#   sudo bash server-health-check.sh [--strict]
#   --strict   exit 1 when a warning is found (useful for cron monitoring)
#
# The script changes nothing on the system. Output is plain text and safe to
# paste into a support ticket (host IPs/hostnames are printed; remove them
# first if you do not want them shared).
set -uo pipefail

STRICT=0
[[ "${1:-}" == "--strict" ]] && STRICT=1
WARNINGS=0

warn() { echo "WARNING: $*"; WARNINGS=$((WARNINGS + 1)); }
section() { printf '\n== %s ==\n' "$*"; }

section "Host"
echo "Date (UTC):   $(date -u '+%Y-%m-%d %H:%M:%S')"
echo "Hostname:     $(hostname)"
echo "OS:           $(lsb_release -ds 2>/dev/null || grep '^PRETTY_NAME=' /etc/os-release | cut -d= -f2- | tr -d '"')"
echo "Kernel:       $(uname -r)"
echo "Uptime:       $(uptime -p 2>/dev/null || uptime)"
echo "CPU cores:    $(nproc)"

section "Load and memory"
uptime
free -h
AVAIL_PCT=$(free | awk '/^Mem:/ {printf "%d", ($7/$2)*100}')
echo "Memory available: ${AVAIL_PCT}%"
[[ "${AVAIL_PCT:-100}" -lt 10 ]] && warn "Less than 10% of RAM is available."

section "Disk"
df -h /
DISK_PCT=$(df / | awk 'NR==2 {gsub("%","",$5); print $5}')
[[ "${DISK_PCT:-0}" -gt 85 ]] && warn "Root filesystem is ${DISK_PCT}% full."

section "Failed services"
FAILED=$(systemctl --failed --no-legend 2>/dev/null || true)
if [[ -n "$FAILED" ]]; then
  echo "$FAILED"
  warn "One or more systemd units are in failed state."
else
  echo "none"
fi

section "Listening ports (tcp/udp)"
if [[ "$(id -u)" -eq 0 ]]; then
  ss -tulpn 2>/dev/null || ss -tuln
else
  echo "(run with sudo for process names)"
  ss -tuln
fi

section "Pending updates"
if command -v apt-get &>/dev/null; then
  PENDING=$(apt list --upgradable 2>/dev/null | tail -n +2 | wc -l)
  echo "Upgradable packages: $PENDING"
else
  echo "apt not found, skipped."
fi

section "Recent SSH authentication failures (24h)"
if command -v journalctl &>/dev/null; then
  FAILS=$(journalctl -u ssh --since "24 hours ago" --no-pager 2>/dev/null | grep -c 'Failed password' || true)
  echo "Failed password attempts: $FAILS"
  [[ "${FAILS:-0}" -gt 50 ]] && warn "More than 50 failed SSH password attempts in 24h; key-only login and fail2ban are recommended."
else
  echo "journalctl not found, skipped."
fi

section "Top processes by memory"
ps aux --sort=-%mem 2>/dev/null | head -8 || ps aux | head -8

printf '\n== Summary ==\n'
if [[ "$WARNINGS" -eq 0 ]]; then
  echo "No warnings."
else
  echo "Warnings: $WARNINGS"
fi

[[ "$STRICT" -eq 1 && "$WARNINGS" -gt 0 ]] && exit 1
exit 0
