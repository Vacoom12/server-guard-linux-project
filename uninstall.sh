#!/usr/bin/env bash
# Project: ServerGuard
# Member Name 1: 67050122 ญาณภัทร ศรศักดิ์
# Member Name 2: 67050206 ธนกฤต สว่างอัมพร 
# Member Name 3: 67050534 ศักดิ์สกุล เจียระพงษ์

set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
CONFIG_FILE="/etc/myproject/myproject.conf"
LOG_FILE="/var/log/myproject.log"
VERBOSE=0
DRY_RUN=0

log() {
    local level="$1"; shift
    echo "$(date '+%F %T') [$level] $*" | tee -a "$LOG_FILE" >&2
}

debug() {
    if (( VERBOSE )); then log DEBUG "$*"; fi
}

run() {
    if (( DRY_RUN )); then log INFO "[dry-run] $*"; else "$@"; fi
}

usage() {
    cat <<EOF
Usage: $SCRIPT_NAME [-c config] [-v] [-n] [-h]
  -c FILE  ระบุไฟล์ config
  -v       แสดงรายละเอียดการทำงาน
  -n       dry-run (แสดงสิ่งที่จะทำ แต่ไม่ทำจริง)
  -h       แสดงวิธีใช้
EOF
}

check_deps() {
    local cmd
    for cmd in "$@"; do
        command -v "$cmd" >/dev/null || { log ERROR "ไม่พบคำสั่ง $cmd"; exit 1; }
    done
}

main() {
    while getopts ":c:vnh" opt; do
        case $opt in
            c) CONFIG_FILE="$OPTARG" ;;
            v) VERBOSE=1 ;;
            n) DRY_RUN=1 ;;
            h) usage; exit 0 ;;
            *) usage; exit 2 ;;
        esac
    done

    [[ -r "$CONFIG_FILE" ]] || { echo "อ่าน config ไม่ได้: $CONFIG_FILE" >&2; exit 1; }
    # shellcheck source=/dev/null
    source "$CONFIG_FILE"

    check_deps date

    log INFO "เริ่มทำงาน"
    debug "ใช้ config: $CONFIG_FILE"

    # TODO: งานหลักของโปรเจค เรียกคำสั่งที่เปลี่ยนแปลงระบบผ่าน run เช่น
    # run tar czf "$BACKUP_DIR/backup.tar.gz" "$SOURCE_DIR"

    log INFO "ทำงานเสร็จสิ้น"
}

main "$@"