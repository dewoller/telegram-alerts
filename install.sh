# ABOUTME: Installer script that symlinks the alert script and sets up the cron job.
# ABOUTME: Run with sudo on the target host after cloning the repo.
#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ $EUID -ne 0 ]]; then
  echo "Run with sudo: sudo ./install.sh" >&2
  exit 1
fi

if [[ ! -f "${SCRIPT_DIR}/.env" ]]; then
  echo "Missing .env file. Copy .env.example to .env and add your credentials first." >&2
  exit 1
fi

if [[ ! -f "${SCRIPT_DIR}/config.env" ]]; then
  echo "Missing config.env file. Copy config.env.example to config.env and set your paths." >&2
  exit 1
fi

# Make the main script executable
chmod +x "${SCRIPT_DIR}/diskspace_telegram.sh"

# Create cron.hourly entry
cat > /etc/cron.hourly/diskspace-telegram << EOF
#!/bin/sh
${SCRIPT_DIR}/diskspace_telegram.sh
EOF
chmod +x /etc/cron.hourly/diskspace-telegram

echo "Installed. Disk space alerts will run hourly."
echo "Test with: ${SCRIPT_DIR}/diskspace_telegram.sh"
