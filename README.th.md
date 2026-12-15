# วอลเปเปอร์วิดีโอ

[ดาวน์โหลด](https://github.com/pontelis/video-wallpaper/releases) · [ทุกภาษา](README.md#languages) · [สร้างจากซอร์สโค้ด](README.md#build-and-test)

เล่นวิดีโอจากเครื่องแบบวนซ้ำโดยปิดเสียงไว้ด้านหลังไอคอนบนเดสก์ท็อป ไม่ต้องสร้างบัญชีและไฟล์จะยังอยู่ในเครื่องของคุณ

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## เพิ่มวิดีโอ

เลือกไฟล์ MP4 ที่เข้ารหัสด้วย H.264 ปิดการเปลี่ยนอัตโนมัติเพื่อเล่นวิดีโอเดียวซ้ำ หรือเลือกช่วงเวลาตั้งแต่ 1 นาทีถึง 1 ชั่วโมง ในโหมดแบตเตอรี่ต่ำ วิดีโอจะหยุดชั่วคราวเมื่อแบตเตอรี่ลดลงเหลือ 20% หรือน้อยกว่า

- **เปลี่ยนวิดีโอ** — ปิด / 1 / 5 / 10 / 15 / 30 / 60 min
- **นำออก** — ไฟล์ต้นฉบับจะยังอยู่ในดิสก์

## การตั้งค่า → ซิงค์หน้าจอล็อก

ทุกคนมองเห็นได้ก่อนปลดล็อก

> Windows / Linux · [v1.3.0+](https://github.com/pontelis/video-wallpaper/releases/tag/v1.3.0)

### macOS 26–27 · Aerial

ฟีเจอร์ทดลองนี้จะเปลี่ยนพื้นหลังของทุกพื้นที่ทำงาน สร้างสำเนาวิดีโอความยาว 80 วินาที และสำรองการตั้งค่าเดิมไว้

### Windows 10/11 · ใช้ภาพนิ่งบนหน้าจอล็อก

หน้าจอล็อกจะแสดงภาพนิ่งหนึ่งเฟรมจากวิดีโอที่เลือก เมื่อปิดการซิงค์ ภาพล่าสุดจะยังคงอยู่

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

สำหรับ GNOME ให้เปิดใช้ส่วนขยายแรก ส่วน Plasma 6 ให้เลือกปลั๊กอินที่สองในการตั้งค่าหน้าจอล็อก ตรวจสอบการตั้งค่าเสียงของปลั๊กอินด้วย

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
