#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: กรุณารันด้วย root หรือ sudo: sudo ./uninstall.sh" >&2
    exit 1
fi

if command -v systemctl >/dev/null 2>&1; then
    systemctl disable serverguard-report.timer 2>/dev/null || true
    systemctl stop   serverguard-report.timer  2>/dev/null || true
    systemctl stop   serverguard-report.service 2>/dev/null || true

    systemctl disable serverguard.timer 2>/dev/null || true
    systemctl stop   serverguard.timer  2>/dev/null || true
    systemctl stop   serverguard.service 2>/dev/null || true

    systemctl daemon-reload
fi

rm -f /usr/local/bin/serverguard.sh
rm -f /etc/serverguard/serverguard.conf
rm -rf /etc/serverguard
rm -f /etc/systemd/system/serverguard.service
rm -f /etc/systemd/system/serverguard.timer
rm -f /etc/systemd/system/serverguard-report.service
rm -f /etc/systemd/system/serverguard-report.timer
rm -f /etc/logrotate.d/serverguard
rm -rf /var/log/serverguard
rm -f /var/log/serverguard.log

echo "ServerGuard uninstalled successfully."
