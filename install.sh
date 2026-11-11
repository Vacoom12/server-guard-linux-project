#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_BIN_DIR="/usr/local/bin"
INSTALL_CONF_DIR="/etc/serverguard"
SYSTEMD_DIR="/etc/systemd/system"
LOGROTATE_DIR="/etc/logrotate.d"

mkdir -p "$INSTALL_CONF_DIR"
mkdir -p "$INSTALL_BIN_DIR"
mkdir -p "$LOGROTATE_DIR"

install -m 755 "$REPO_ROOT/bin/serverguard.sh" "$INSTALL_BIN_DIR/serverguard.sh"
install -m 644 "$REPO_ROOT/conf/serverguard.conf" "$INSTALL_CONF_DIR/serverguard.conf"
install -m 644 "$REPO_ROOT/systemd/serverguard.service" "$SYSTEMD_DIR/serverguard.service"
install -m 644 "$REPO_ROOT/systemd/serverguard.timer" "$SYSTEMD_DIR/serverguard.timer"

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
    systemctl status serverguard.timer --no-pager --lines=6 || true
else
    echo "systemctl not found; skipped enabling timer."
fi

echo "ServerGuard installed successfully."
echo "Run: serverguard.sh -h"
