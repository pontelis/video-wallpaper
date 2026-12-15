# 동영상 배경화면

[다운로드](https://github.com/pontelis/video-wallpaper/releases) · [언어 목록](README.md#languages) · [소스에서 빌드](README.md#build-and-test)

데스크톱 아이콘 뒤에서 로컬 동영상을 소리 없이 반복 재생합니다. 계정이 필요 없으며 파일은 컴퓨터에 그대로 남습니다.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## 동영상 추가

H.264로 인코딩한 MP4 파일을 선택하세요. 한 영상만 반복하려면 자동 전환을 끄세요. 전환 간격은 1분부터 1시간까지 설정할 수 있습니다. 절전 모드에서는 배터리로 작동할 때 잔량이 20% 이하가 되면 재생이 멈춥니다.

- **동영상 변경** — 끄기 / 1 / 5 / 10 / 15 / 30 / 60 min
- **제거** — 원본 파일은 디스크에 남습니다.

## 설정 → 잠금 화면 동기화

잠금을 해제하기 전에 누구나 볼 수 있습니다.

> Windows / Linux · [v1.3.0+](https://github.com/pontelis/video-wallpaper/releases/tag/v1.3.0)

### macOS 26–27 · Aerial

실험 기능입니다. 80초짜리 사본을 만들고 설정을 백업한 뒤 모든 공간과 디스플레이의 배경화면을 바꿉니다.

### Windows 10/11 · 잠금 화면에 정지 이미지 사용

현재 동영상에서 정지 이미지 한 장을 추출합니다. 동기화를 끄면 마지막 이미지가 유지됩니다.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

GNOME에서는 첫 번째 확장 기능을 켜세요. Plasma 6에서는 잠금 화면 설정에서 두 번째 플러그인을 선택하세요. 플러그인 볼륨도 확인하세요.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
