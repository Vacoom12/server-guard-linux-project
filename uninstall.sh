#!/usr/bin/env bash
set -euo pipefail

if command -v systemctl >/dev/null 2>&1; then
    systemctl disable serverguard.timer 2>/dev/null || true
    systemctl stop serverguard.timer 2>/dev/null || true
    systemctl stop serverguard.service 2>/dev/null || true
    systemctl daemon-reload
fi

rm -f /usr/local/bin/serverguard.sh
rm -f /etc/serverguard/serverguard.conf
rm -rf /etc/serverguard
rm -f /etc/systemd/system/serverguard.service
rm -f /etc/systemd/system/serverguard.timer
rm -f /etc/logrotate.d/serverguard
rm -rf /var/log/serverguard
rm -f /var/log/serverguard.log

echo "ServerGuard uninstalled successfully."
