# telegram-alerts

Disk space monitoring with Telegram notifications. Sends an alert when any monitored path exceeds a usage threshold.

## Setup

```bash
git clone git@github.com:dewoller/telegram-alerts.git
cd telegram-alerts
cp .env.example .env        # add your Telegram bot token and chat ID
cp config.env.example config.env  # set paths and threshold for this host
sudo ./install.sh
```

## Uninstall

```bash
sudo ./uninstall.sh
```

## Manual test

```bash
./diskspace_telegram.sh
```

## Tests

```bash
shellcheck *.sh test/*.bats
bats test/
```

The tests replace `df` and `curl` with stubs, so they never contact Telegram. CI runs both on every push.

## Licence

MIT
