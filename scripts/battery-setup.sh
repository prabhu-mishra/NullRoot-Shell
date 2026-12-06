#!/usr/bin/env bash
# One-time setup for the battery charge limit in NullRoot Settings.
# Installs a udev rule so the wheel group may write the limit (no password
# prompts afterwards), then applies it right away.
set -e
if [ "$(id -u)" -ne 0 ]; then exec sudo "$0" "$@"; fi
here="$(cd "$(dirname "$0")" && pwd)"
if ! ls /sys/class/power_supply/BAT*/charge_control_end_threshold >/dev/null 2>&1; then
    echo "This laptop's battery has no charge limit control (charge_control_end_threshold)."
    exit 1
fi
install -m 644 "$here/99-nullroot-battery.rules" /etc/udev/rules.d/99-nullroot-battery.rules
udevadm control --reload-rules
udevadm trigger --subsystem-match=power_supply --action=change
sleep 1
ls -l /sys/class/power_supply/BAT*/charge_control_end_threshold
echo "Done. Set the limit in NullRoot Settings → Power & battery."
