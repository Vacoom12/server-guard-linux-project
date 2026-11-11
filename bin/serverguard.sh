#!/usr/bin/env bash
# Project: ServerGuard
# Member Name 1: 67050122 ญาณภัทร ศรศักดิ์
# Member Name 2: 67050206 ธนกฤต สว่างอัมพร 
# Member Name 3: 67050534 ศักดิ์สกุล เจียระพงษ์

set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
CONFIG_FILE="/etc/serverguard/serverguard.conf"
LOG_FILE="/var/log/serverguard.log"
REPORT_DIR="/var/log/serverguard"
VERBOSE=0
DRY_RUN=0

usage() {
    cat <<EOF
Usage: $SCRIPT_NAME [-c config] [-v] [-n] [-h]
  -c FILE   ระบุไฟล์ config
  -v        แสดงรายละเอียดการทำงาน
  -n        dry-run (แสดงสิ่งที่จะทำ แต่ไม่ทำจริง)
  -h        แสดงวิธีใช้
EOF
}

log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp
    timestamp="$(date '+%F %T')"

    if [[ ! -d "$(dirname "$LOG_FILE")" ]]; then
        mkdir -p "$(dirname "$LOG_FILE")"
    fi

    printf '%s [%s] %s\n' "$timestamp" "$level" "$message" | tee -a "$LOG_FILE" >&2
}

debug() {
    if (( VERBOSE )); then
        log "DEBUG" "$*"
    fi
}

check_deps() {
    local cmd
    for cmd in "$@"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            log "ERROR" "ไม่พบคำสั่งที่จำเป็น: $cmd"
            exit 1
        fi
    done
}

load_config() {
    local cfg_path="$1"

    if [[ ! -r "$cfg_path" ]]; then
        log "ERROR" "ไม่สามารถอ่านไฟล์ config: $cfg_path"
        exit 1
    fi

    # shellcheck disable=SC1090
    source "$cfg_path"

    CPU_THRESHOLD="${CPU_THRESHOLD:-80}"
    MEM_THRESHOLD="${MEM_THRESHOLD:-80}"
    DISK_THRESHOLD="${DISK_THRESHOLD:-85}"
    SERVICES="${SERVICES:-ssh cron nginx}"
    LOG_FILE="${LOG_FILE:-/var/log/serverguard.log}"
    REPORT_DIR="${REPORT_DIR:-/var/log/serverguard}"
    SUMMARY_TIME="${SUMMARY_TIME:-23:55}"

    if [[ -z "${CPU_THRESHOLD}" || -z "${MEM_THRESHOLD}" || -z "${DISK_THRESHOLD}" ]]; then
        log "ERROR" "ค่าขีดจำกัดใน config ไม่ครบถ้วน"
        exit 1
    fi

    if [[ ! -d "$(dirname "$LOG_FILE")" ]]; then
        mkdir -p "$(dirname "$LOG_FILE")"
    fi

    if [[ ! -d "$REPORT_DIR" ]]; then
        mkdir -p "$REPORT_DIR"
    fi
}

collect_cpu_usage() {
    local cpu_value="0"

    if command -v top >/dev/null 2>&1; then
        cpu_value="$(top -bn1 2>/dev/null | awk '/^%Cpu/ {print 100 - $8}')"
    elif command -v vmstat >/dev/null 2>&1; then
        cpu_value="$(vmstat 1 2 2>/dev/null | tail -n 1 | awk '{print 100 - $15}')"
    else
        log "ERROR" "ไม่พบ top หรือ vmstat สำหรับการตรวจ CPU"
        exit 1
    fi

    cpu_value="${cpu_value%%.*}"
    if [[ "$cpu_value" =~ ^[0-9]+$ ]]; then
        echo "$cpu_value"
    else
        echo "0"
    fi
}

collect_memory_usage() {
    local mem_value
    if command -v free >/dev/null 2>&1; then
        mem_value="$(free 2>/dev/null | awk '/^Mem:/ {printf "%.0f", ($3/$2)*100}')"
    else
        log "ERROR" "ไม่พบคำสั่ง free สำหรับการตรวจ Memory"
        exit 1
    fi

    if [[ "$mem_value" =~ ^[0-9]+$ ]]; then
        echo "$mem_value"
    else
        echo "0"
    fi
}

collect_disk_usage() {
    local usage_line mount usage
    while read -r usage_line; do
        [[ -n "$usage_line" ]] || continue
        mount="$(echo "$usage_line" | awk '{print $1}')"
        usage="$(echo "$usage_line" | awk '{print $2}')"
        usage="${usage%%%}"

        if [[ "$usage" =~ ^[0-9]+$ ]] && (( usage >= DISK_THRESHOLD )); then
            log "WARN" "Disk usage บน $mount คือ ${usage}% (threshold ${DISK_THRESHOLD}%)"
        else
            debug "Disk usage บน $mount คือ ${usage}%"
        fi
    done < <(df -P 2>/dev/null | awk 'NR>1 {print $6, $5}')
}

check_service_status() {
    local service_name="$1"
    local status="inactive"

    if command -v systemctl >/dev/null 2>&1; then
        if systemctl is-active --quiet "$service_name" 2>/dev/null; then
            status="active"
        fi
    elif command -v service >/dev/null 2>&1; then
        if service "$service_name" status >/dev/null 2>&1; then
            status="active"
        fi
    elif command -v pgrep >/dev/null 2>&1; then
        if pgrep -x "$service_name" >/dev/null 2>&1; then
            status="active"
        fi
    fi

    if [[ "$status" == "active" ]]; then
        debug "Service $service_name ทำงานปกติ"
    else
        log "WARN" "Service $service_name ไม่ทำงาน"
    fi
}

generate_daily_summary() {
    local summary_file
    local cpu_usage mem_usage

    if (( DRY_RUN )); then
        log "INFO" "[dry-run] จะสร้าง Daily Summary Report ที่ $REPORT_DIR"
        return 0
    fi

    cpu_usage="$(collect_cpu_usage)"
    mem_usage="$(collect_memory_usage)"
    summary_file="$REPORT_DIR/daily-summary-$(date +%F).log"

    {
        echo "=== Daily Summary Report ==="
        echo "Timestamp: $(date '+%F %T')"
        echo "CPU Usage: ${cpu_usage}%"
        echo "Memory Usage: ${mem_usage}%"
        echo "Disk Usage:"
        df -P 2>/dev/null | awk 'NR>1 {printf "  %-20s %s\n", $6, $5}'
        echo "Services:"
        for svc in ${SERVICES}; do
            printf '  %-15s %s\n' "$svc" "$(if command -v systemctl >/dev/null 2>&1; then systemctl is-active --quiet "$svc" 2>/dev/null && echo active || echo inactive; else echo inactive; fi)"
        done
    } > "$summary_file"

    log "INFO" "Daily summary report ถูกบันทึกที่ $summary_file"
}

main() {
    local opt
    local cpu_usage mem_usage

    while getopts ":c:vnh" opt; do
        case "$opt" in
            c)
                CONFIG_FILE="$OPTARG"
                ;;
            v)
                VERBOSE=1
                ;;
            n)
                DRY_RUN=1
                ;;
            h)
                usage
                exit 0
                ;;
            *)
                usage
                exit 2
                ;;
        esac
    done

    if [[ ! -r "$CONFIG_FILE" ]]; then
        log "ERROR" "ไม่พบไฟล์ config: $CONFIG_FILE"
        exit 1
    fi

    load_config "$CONFIG_FILE"

    check_deps awk cut date df free grep sed sort tee
    if ! command -v top >/dev/null 2>&1 && ! command -v vmstat >/dev/null 2>&1; then
        log "ERROR" "ไม่พบ top หรือ vmstat ที่จำเป็นสำหรับการตรวจ CPU"
        exit 1
    fi

    if (( DRY_RUN )); then
        log "INFO" "[dry-run] เริ่มตรวจสุขภาพ Server โดยไม่มีการบันทึกไฟล์จริง"
    else
        log "INFO" "เริ่มตรวจสุขภาพ Server"
    fi

    debug "โหลด config จาก $CONFIG_FILE"

    cpu_usage="$(collect_cpu_usage)"
    mem_usage="$(collect_memory_usage)"

    if (( cpu_usage >= CPU_THRESHOLD )); then
        log "WARN" "CPU usage เกิน threshold: ${cpu_usage}% > ${CPU_THRESHOLD}%"
    else
        debug "CPU usage ปกติ: ${cpu_usage}%"
    fi

    if (( mem_usage >= MEM_THRESHOLD )); then
        log "WARN" "Memory usage เกิน threshold: ${mem_usage}% > ${MEM_THRESHOLD}%"
    else
        debug "Memory usage ปกติ: ${mem_usage}%"
    fi

    collect_disk_usage

    for svc in ${SERVICES}; do
        check_service_status "$svc"
    done

    if [[ "$(date '+%H:%M')" == "$SUMMARY_TIME" ]]; then
        generate_daily_summary
    fi

    log "INFO" "ตรวจสุขภาพ Server เสร็จสิ้น"
    exit 0
}

main "$@"