# ServerGuard

ServerGuard เป็น bash script สำหรับตรวจสุขภาพเซิร์ฟเวอร์แบบอัตโนมัติ

## ฟีเจอร์
- ตรวจ CPU usage
- ตรวจ Memory usage
- ตรวจ Disk usage ทุก mount
- ตรวจสถานะ service ที่กำหนดใน config
- บันทึก log ระดับ INFO/WARN/ERROR
- สร้าง Daily Summary Report
- ทำงานทุก 5 นาทีผ่าน systemd timer

## การติดตั้ง
```bash
sudo ./install.sh
```

## การใช้งาน
```bash
serverguard.sh -h
serverguard.sh -v -n
serverguard.sh -c /etc/serverguard/serverguard.conf
```

## การถอนติดตั้ง
```bash
sudo ./uninstall.sh
```
