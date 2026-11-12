# ServerGuard

ServerGuard เป็น bash script สำหรับตรวจสุขภาพเซิร์ฟเวอร์แบบอัตโนมัติ  

## สมาชิก

| รหัสนักศึกษา | ชื่อ-สกุล |
|---|---|
| 67050122 | ญาณภัทร ศรศักดิ์ |
| 67050206 | ธนกฤต สว่างอัมพร |
| 67050534 | ศักดิ์สกุล เจียระพงษ์ |

## ฟีเจอร์

- ตรวจ CPU usage 
- ตรวจ Memory usage 
- ตรวจ Disk usage ทุก partition 
- ตรวจสถานะ service ที่กำหนดใน config 
- บันทึก log ระดับ INFO / WARN / CRITICAL / ERROR
- สร้าง Daily Summary Report ทุกวัน 23:55
- ทำงานทุก 5 นาทีผ่าน systemd timer 

## การติดตั้ง
```bash
sudo ./install.sh
```

## การใช้งาน
```bash
# ดูวิธีใช้
serverguard.sh -h

# รันตรวจสุขภาพพร้อมแสดงรายละเอียด
sudo serverguard.sh -v

# dry-run (ไม่เขียนไฟล์จริง)
sudo serverguard.sh -n

# ระบุไฟล์ config เอง
sudo serverguard.sh -c /path/to/custom.conf

# สร้าง daily report ทันที
sudo serverguard.sh -r
```

## ตัวอย่าง config (`config/serverguard.conf`)

```bash
# CPU: WARN >= 80%, CRITICAL >= 95%
CPU_THRESHOLD=80
CPU_CRITICAL_THRESHOLD=95

# Memory: WARN >= 80%, CRITICAL >= 95%
MEM_THRESHOLD=80
MEM_CRITICAL_THRESHOLD=95

# Disk: WARN >= 85%, CRITICAL >= 95%
DISK_THRESHOLD=85
DISK_CRITICAL_THRESHOLD=95

# Services ที่ต้องตรวจสอบ (CRITICAL เมื่อไม่ทำงาน)
SERVICES="ssh cron nginx"

# ตำแหน่ง log และรายงาน
LOG_FILE="/var/log/serverguard.log"
REPORT_DIR="/var/log/serverguard"
```

## ดู log

```bash
# log ไฟล์
tail -f /var/log/serverguard.log

# ผ่าน journalctl
journalctl -u serverguard.service -f
journalctl -u serverguard-report.service -f

# ตรวจสถานะ timers
systemctl list-timers serverguard*
```

## ตำแหน่งไฟล์หลังติดตั้ง

| ไฟล์ | ตำแหน่ง |
|---|---|
| สคริปต์ | `/usr/local/bin/serverguard.sh` |
| config | `/etc/serverguard/serverguard.conf` |
| log | `/var/log/serverguard.log` |
| daily report | `/var/log/serverguard/daily-summary-YYYY-MM-DD.log` |
| logrotate | `/etc/logrotate.d/serverguard` |

## การถอนติดตั้ง

```bash
sudo ./uninstall.sh
```
