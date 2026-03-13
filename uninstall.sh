# ABOUTME: Removes the cron job installed by install.sh.
# ABOUTME: Run with sudo on the target host.
#!/bin/bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo: sudo ./uninstall.sh" >&2
  exit 1
fi

rm -f /etc/cron.hourly/diskspace-telegram
echo "Uninstalled. Cron job removed."
