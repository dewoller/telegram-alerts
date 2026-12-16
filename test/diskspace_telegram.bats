#!/usr/bin/env bats
# ABOUTME: Tests for diskspace_telegram.sh. df and curl are replaced by stubs on
# ABOUTME: PATH, so nothing is ever sent to Telegram and disk usage is simulated.

bats_require_minimum_version 1.5.0

setup() {
  REPO_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  WORK="$BATS_TEST_TMPDIR/app"
  STUBS="$BATS_TEST_TMPDIR/stubs"
  CURL_LOG="$BATS_TEST_TMPDIR/curl.log"
  mkdir -p "$WORK" "$STUBS"

  # The script reads config.env and .env from its own directory, so run a copy.
  cp "$REPO_DIR/diskspace_telegram.sh" "$WORK/"

  # df stub: report STUB_USAGE percent used for whatever path is asked about.
  cat > "$STUBS/df" <<'STUB'
#!/bin/bash
echo "Filesystem 1024-blocks Used Available Capacity Mounted on"
echo "/dev/stub 1000 ${STUB_USAGE:-50} 0 ${STUB_USAGE:-50}% ${!#}"
STUB

  # curl stub: record the arguments instead of making a request.
  cat > "$STUBS/curl" <<STUB
#!/bin/bash
printf '%s\n' "\$@" >> "$CURL_LOG"
STUB
  chmod +x "$STUBS/df" "$STUBS/curl"

  export PATH="$STUBS:$PATH"
  unset TELEGRAM_BOT_TOKEN TELEGRAM_CHAT_ID DISK_THRESHOLD
}

write_env() {
  cat > "$WORK/.env" <<'ENV'
TELEGRAM_BOT_TOKEN=test-token
TELEGRAM_CHAT_ID=12345
ENV
}

@test "usage at or above threshold sends one alert" {
  write_env
  STUB_USAGE=95 DISK_THRESHOLD=90 run "$WORK/diskspace_telegram.sh"
  [ "$status" -eq 0 ]
  [ -f "$CURL_LOG" ]
  grep -q '^https://api.telegram.org/bottest-token/sendMessage$' "$CURL_LOG"
  grep -q '^chat_id=12345$' "$CURL_LOG"
  grep -q '^Usage: 95%$' "$CURL_LOG"
  [ "$(grep -c '/sendMessage$' "$CURL_LOG")" -eq 1 ]
}

@test "usage below threshold sends nothing" {
  write_env
  STUB_USAGE=89 DISK_THRESHOLD=90 run "$WORK/diskspace_telegram.sh"
  [ "$status" -eq 0 ]
  [ ! -e "$CURL_LOG" ]
}

@test "missing Telegram credentials exits 1 with an error and sends nothing" {
  STUB_USAGE=99 run --separate-stderr "$WORK/diskspace_telegram.sh"
  [ "$status" -eq 1 ]
  [ "$stderr" = "Missing TELEGRAM_BOT_TOKEN or TELEGRAM_CHAT_ID.
Copy .env.example to .env and fill in your credentials." ]
  [ ! -e "$CURL_LOG" ]
}

@test "DISK_THRESHOLD set in config.env is honoured" {
  write_env
  echo 'DISK_THRESHOLD=50' > "$WORK/config.env"
  STUB_USAGE=60 run "$WORK/diskspace_telegram.sh"
  [ "$status" -eq 0 ]
  [ -f "$CURL_LOG" ]
  grep -q '^Threshold: 50%$' "$CURL_LOG"
}

@test "every path in CHECK_PATHS is checked" {
  write_env
  printf '%s\n' 'DISK_THRESHOLD=90' 'CHECK_PATHS=("/" "/data")' > "$WORK/config.env"
  STUB_USAGE=95 run "$WORK/diskspace_telegram.sh"
  [ "$status" -eq 0 ]
  grep -q '^Path: /$' "$CURL_LOG"
  grep -q '^Path: /data$' "$CURL_LOG"
}
