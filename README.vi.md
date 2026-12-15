# Hình nền video

[Tải xuống](https://github.com/pontelis/video-wallpaper/releases) · [Tất cả ngôn ngữ](README.md#languages) · [Biên dịch từ mã nguồn](README.md#build-and-test)

Phát lặp lại video trên máy, không có âm thanh, phía sau các biểu tượng trên màn hình nền. Không cần tài khoản và các tệp vẫn nằm trên máy của bạn.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## Thêm video

Chọn tệp MP4 dùng H.264. Tắt tính năng tự chuyển để lặp lại một video hoặc chọn khoảng thời gian từ 1 phút đến 1 giờ. Ở chế độ pin yếu, video sẽ tạm dừng khi mức pin giảm xuống 20% hoặc thấp hơn.

- **Đổi video** — Tắt / 1 / 5 / 10 / 15 / 30 / 60 min
- **Gỡ** — Tệp gốc vẫn còn trên ổ đĩa.

## Cài đặt → Đồng bộ màn hình khóa

Mọi người đều có thể xem trước khi mở khóa.

> Bản 1.2.0 chưa có tính năng màn hình khóa cho Windows và Linux. Hãy biên dịch từ mã nguồn để dùng thử.

### macOS 26–27 · Aerial

Tính năng thử nghiệm này thay đổi hình nền của mọi không gian làm việc, tạo các bản sao dài 80 giây và sao lưu cài đặt trước đó.

### Windows 10/11 · Dùng khung hình tĩnh trên màn hình khóa

Màn hình khóa hiển thị một khung hình tĩnh từ video đang chọn. Khi bạn tắt đồng bộ hóa, hình ảnh cuối cùng vẫn được giữ lại.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

Trên GNOME, bật tiện ích mở rộng đầu tiên. Trên Plasma 6, chọn tiện ích thứ hai trong phần cài đặt màn hình khóa. Kiểm tra cài đặt âm thanh của tiện ích.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
