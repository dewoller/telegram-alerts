#!/bin/bash
# ABOUTME: Monitors disk usage on configured paths and sends Telegram alerts
# ABOUTME: when usage exceeds a configurable threshold percentage.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

CONFIG_FILE="${SCRIPT_DIR}/config.env"
ENV_FILE="${SCRIPT_DIR}/.env"

# Load config (paths, threshold overrides)
if [[ -f "$CONFIG_FILE" ]]; then
  # shellcheck disable=SC1090
  source "$CONFIG_FILE"
fi

# Load secrets (Telegram credentials)
if [[ -f "$ENV_FILE" ]]; then
  # shellcheck disable=SC1090
  source "$ENV_FILE"
fi

# Read after config.env so its DISK_THRESHOLD takes effect
THRESHOLD="${DISK_THRESHOLD:-90}"

if [[ -z "${TELEGRAM_BOT_TOKEN:-}" || -z "${TELEGRAM_CHAT_ID:-}" ]]; then
  echo "Missing TELEGRAM_BOT_TOKEN or TELEGRAM_CHAT_ID." >&2
  echo "Copy .env.example to .env and fill in your credentials." >&2
  exit 1
fi

# Default paths if not set in config.env
CHECK_PATHS=("${CHECK_PATHS[@]:-/}")

alert() {
  local path="$1" usage="$2"
  # Assigning with local masks a failing $(date -Is) (GNU-only flag), so the
  # alert still goes out with an empty Time rather than aborting under set -e.
  # shellcheck disable=SC2155
  local msg="⚠️ Disk usage high
Path: ${path}
Usage: ${usage}%
Threshold: ${THRESHOLD}%
Host: $(hostname)
Time: $(date -Is)"
  curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
    -d "chat_id=${TELEGRAM_CHAT_ID}" \
    -d "text=${msg}" \
    -d "parse_mode=HTML" >/dev/null
}

for path in "${CHECK_PATHS[@]}"; do
  if df -P "$path" >/dev/null 2>&1; then
    usage=$(df -P "$path" | awk 'NR==2 {gsub("%","",$5); print $5}')
    if [[ "$usage" -ge "$THRESHOLD" ]]; then
      alert "$path" "$usage"
    fi
  fi
done
