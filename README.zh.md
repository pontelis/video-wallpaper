# 视频壁纸

[下载](https://github.com/pontelis/video-wallpaper/releases) · [所有语言](README.md#languages) · [从源码构建](README.md#build-and-test)

在桌面图标后静音循环播放本地视频。无需注册，文件保留在本机。

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## 添加视频

建议选择采用 H.264 编码的 MP4 文件。关闭轮换即可循环播放一个视频，也可以设置 1 分钟至 1 小时的切换间隔。仅使用电池供电且电量降至 20% 或以下时，省电模式会暂停播放。

- **更换视频** — 关闭 / 1 / 5 / 10 / 15 / 30 / 60 min
- **移除** — 原始文件将保留在磁盘上。

## 设置 → 同步锁定屏幕

解锁前任何人都能看到。

> Windows / Linux · [v1.3.0+](https://github.com/pontelis/video-wallpaper/releases/tag/v1.3.0)

### macOS 26–27 · Aerial

此实验功能会生成 80 秒的视频副本，备份原设置，并更改所有空间和显示器的墙纸。

### Windows 10/11 · 锁屏使用视频静帧

使用当前视频中的一帧静态画面。关闭同步后会保留最后一张图片。

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

在 GNOME 上启用第一个扩展，或在 Plasma 6 的锁屏设置中选择第二个插件。请检查插件音量。

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
