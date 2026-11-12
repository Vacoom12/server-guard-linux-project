#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "ERROR: กรุณารันด้วย root หรือ sudo: sudo ./install.sh" >&2
    exit 1
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_BIN_DIR="/usr/local/bin"
INSTALL_CONF_DIR="/etc/serverguard"
SYSTEMD_DIR="/etc/systemd/system"
LOGROTATE_DIR="/etc/logrotate.d"

mkdir -p "$INSTALL_CONF_DIR"
mkdir -p "$INSTALL_BIN_DIR"
mkdir -p "$LOGROTATE_DIR"

install -m 755 "$REPO_ROOT/bin/serverguard.sh"                      "$INSTALL_BIN_DIR/serverguard.sh"
install -m 644 "$REPO_ROOT/config/serverguard.conf"                 "$INSTALL_CONF_DIR/serverguard.conf"
install -m 644 "$REPO_ROOT/systemd/serverguard.service"             "$SYSTEMD_DIR/serverguard.service"
install -m 644 "$REPO_ROOT/systemd/serverguard.timer"               "$SYSTEMD_DIR/serverguard.timer"
install -m 644 "$REPO_ROOT/systemd/serverguard-report.service"      "$SYSTEMD_DIR/serverguard-report.service"
install -m 644 "$REPO_ROOT/systemd/serverguard-report.timer"        "$SYSTEMD_DIR/serverguard-report.timer"

cat > "$LOGROTATE_DIR/serverguard" <<'EOF'
/var/log/serverguard.log /var/log/serverguard/*.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    create 0640 root root
}
EOF

if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload

    systemctl enable serverguard.timer
    systemctl start serverguard.timer

    systemctl enable serverguard-report.timer
    systemctl start serverguard-report.timer

    systemctl status serverguard.timer --no-pager --lines=4 || true
    systemctl status serverguard-report.timer --no-pager --lines=4 || true
else
    echo "systemctl not found; skipped enabling timers."
fi

echo "ServerGuard installed successfully."
echo "  health-check timer : serverguard.timer  (every 5 min)"
echo "  daily-report timer : serverguard-report.timer (23:55 daily)"
echo "Run: serverguard.sh -h"
