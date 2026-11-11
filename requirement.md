# ServerGuard Specification & Agent Instructions

เอกสารฉบับนี้สรุปรายละเอียดข้อกำหนด โครงสร้างโครงการ และตัวอย่างไฟล์สำหรับโปรเจกต์ **ServerGuard - ระบบตรวจสุขภาพ Server** อ้างอิงตามข้อกำหนดในรายวิชา LINUX and OPERATIONS

---

## 1. ข้อมูลโครงการและโจทย์ (Topic 1: ServerGuard)

- **เป้าหมาย:** สร้างเครื่องมืออัตโนมัติด้วย Shell Script (`bash`) สำหรับตรวจวัด CPU load, memory usage, disk usage ในทุก partition และตรวจสอบสถานะ service ที่กำหนดไว้ใน config (เช่น `ssh`, `cron`, `nginx`)
- **เงื่อนไข Threshold & Log:**
  - กำหนดค่า Threshold สำหรับ CPU, Memory, Disk ในไฟล์ config ได้เอง
  - เมื่อค่าเกิน Threshold หรือ service ไม่ทำงาน ให้บันทึก Log ระดับ `WARN` หรือ `CRITICAL`
  - สร้างรายงานสรุปรายวัน (Daily Summary Report)
- **การตั้งเวลาทำงาน (Automation):**
  - ตรวจสุขภาพ Server **ทุกๆ 5 นาที**
  - สรุปรายงานรายวัน **ทุกวัน เวลา 23:55 น.**

---

## 2. โครงสร้างเริ่มต้น Directory & Files (Project Structure)

```text
ServerGuard/
├── README.md
├── install.sh
├── uninstall.sh
├── bin/
│   └── serverguard.sh
├── config/
│   └── serverguard.conf
├── systemd/
│   ├── serverguard.service
│   ├── serverguard.timer
└── docs/
    └── report.pdf
```

## ข้อกําหนดทางเทคนิค

### ส่วนที่ 1: Shell Script
1. ขึ้นต้นด้วย shebang และใช้ set -euo pipefail
2. แบ่งโค้ดเป็นฟังก์ชันอย่างน้อย 4 ฟังก์ชัน และมีฟังก์ชัน main
3. รองรับ option จาก command line อย่างน้อย -h (วิธีใช้), -c (ระบุไฟล์ config), -v (แสดง
รายละเอียด) และ -n (dry-run)
4. อ่านค่าจากไฟล์ config แยกต่างหาก ห้าม hardcode ค่าที่ผู้ใช้อาจต้องการเปลี่ยน
5. ตรวจสอบ input และตรวจว่าคําสั่งที่จําเป็นมีอยู่ในระบบก่อนทํางาน
6. มีฟังก์ชันบันทึก log ที่มี timestamp และระดับ (INFO, WARN, ERROR)
7. ใช้ exit code ที่มีความหมาย: 0 = สําเร็จ, 1 = เกิดข้อผิดพลาด, 2 = ใช้งานผิดวิธี
8. ใช้เครื่องมือประมวลผลข้อความอย่างน้อย 2 ตัวจาก grep, awk, sed, cut, sort, uniq
9. ผ่านการตรวจด้วย shellcheck โดยไม่มี error

### ส่วนที่ 2: การตั้งเวลาทํางาน (เลือก 1 แบบ)
แบบ A: systemd timer
• มีไฟล์ .service แบบ Type=oneshot และไฟล์ .timer ที่คู่กัน
• ใช้ Persistent=true ในกรณีที่เหมาะสม
• ดู log ได้ด้วย journalctl -u <ชื่อ service>
• เมื่อสคริปต์ล้มเหลว systemctl status ต้องแสดงสถานะ failed
แบบ B: Crontab
• ใช้ absolute path ทั้งหมด และกําหนด PATH ใน crontab
• redirect output และ error ไปยังไฟล์ log
• มีการตั้งค่า logrotate สําหรับไฟล์ log ของโปรเจค
• ป้องกันการทํางานซ้อนกันด้วย flock

### ส่วนที่ 3: การติดตั้ง
• มีสคริปต์ install.sh ที่คัดลอกไฟล์ไปยังตําแหน่งที่ถูกต้อง ตั้งสิทธิ์ไฟล์ และเปิดใช้งานการตั้งเวลา โดย
รันซํ้าได้โดยไม่เกิดปัญหา
• มีสคริปต์ uninstall.sh ที่ถอนการติดตั้งได้สะอาด

## สิ่งที่ต้องสาธิตในวันนําเสนอ
1. รัน install.sh บน VM ที่ยังไม่เคยติดตั้ง
2. แสดงว่าการตั้งเวลาทํางานจริง (systemctl list-timers หรือ crontab -l พร้อมหลักฐานจาก log)
3. รันสคริปต์ด้วยมือพร้อม option -h, -v และ -n
4. จําลองสถานการณ์ผิดพลาด เช่น ลบไฟล์ config, ทําให้ disk เต็มตาม threshold หรือปิดเว็บที่เฝ้า
ระวัง แล้วแสดงว่าระบบตรวจพบและบันทึก log อย่างไร
5. รัน uninstall.sh และแสดงว่าถอนการติดตั้งสะอาด

### หมายเหตุ: ฟังก์ชัน log ส่งข้อความออกทาง stderr ด้วย เมื่อรันผ่าน systemd ข้อความจะไปอยู่ใน journal
โดยอัตโนมัติ และใช้ if แทน (( VERBOSE )) && ... ในฟังก์ชัน debug เพราะภายใต้ set -e รูปแบบหลังอาจ
ทําให้สคริปต์หยุดทํางานโดยไม่ตั้งใจ
