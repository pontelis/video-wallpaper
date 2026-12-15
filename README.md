<p align="center"><img src="assets/icon.png" width="88" alt=""></p>

# Video Wallpaper

Play a local video behind your desktop icons. Choose one clip, rotate a playlist or shuffle without repeating the current track. The controls use React and shadcn/ui in the system web view.

[Download builds](https://github.com/pontelis/video-wallpaper/releases) · [Русский](README.ru.md) · [MIT license](LICENSE)

## Start playing

1. Open the app and select **Add videos**. An H.264 MP4 is a good starting point. Playback is muted.
2. Choose **Fill** to crop to the display or **Fit** to keep the entire frame.
3. Set **Change video** to Off, 1, 5, 10, 15, 30 or 60 minutes. The default is 5 minutes.
4. Choose **Power saving**. Low battery pauses video, preview and rotation at 20% or below while discharging. On battery pauses as soon as the computer switches to battery power. Off disables the battery rule. A manual pause survives a change in power source.

The app works offline. It has no account system, analytics or media uploads. Bring your own videos. Removing an item keeps the original file.

## Platform support

| | macOS | Windows | Linux |
|---|---|---|---|
| Playback | AVFoundation | WebView2 with Explorer | mpv on X11, mpvpaper on compatible Wayland compositors |
| Choose one monitor | Yes | Yes | X11. Wayland targets all outputs |
| Pause when covered | Window occlusion | Full-screen foreground window | Maximized or full-screen foreground window on X11 |
| Pause by foreground app | Yes | — | — |
| Lock screen sync | Experimental on macOS 26–27 | — | — |

### macOS 14 and later

Unzip the universal app and move it to Applications. Preview builds have an ad hoc signature and are not notarized. If Gatekeeper blocks a download, build from source locally. Close the panel to keep playback running. Reopen it from the menu bar or launch the app again. **Quit** stops playback and unregisters the login item.

**Match Mission Control background** sets a still frame as the system desktop picture to reduce flashes during transitions. Turning it off attempts to restore the previous image on the current display and Space. Other Spaces can retain that frame. This option is hidden when lock screen sync is enabled.

#### Optional Aerial integration

On macOS 26 and 27, enable **Settings → Sync lock screen** to prepare the library and future imports in the background. Supported H.264 and HEVC clips are cropped to 16:9, looped or trimmed to 80 seconds and encoded at 30 fps in HEVC Main 10, up to 4K. This requires a compatible encoder. Allow several hundred MB per clip. Conversion runs one clip at a time and waits during power saving. The original desktop video can play immediately.

The lock icon indicates the selected system wallpaper. Manual changes and timed rotation use the same selection. If a clip is still encoding, the previous wallpaper stays in place. Select a failed item again to retry.

**This feature uses private macOS file formats.** It adds entries to the user Aerial catalogue, changes the linked desktop and idle wallpaper for all Spaces and displays, and restarts the current user's wallpaper services. This can cause a brief transition. A system update may reset the selection or break compatibility. The system controls animation timing, the password prompt and display sleep. The app does not change authentication, FileVault or the pre-boot login screen.

Turning sync off stops future updates and keeps the last system wallpaper. Choose another wallpaper through System Settings to change it. Removing clips clears their app cache. Published Aerial copies stay in the macOS catalogue and can remain visible on the lock screen. Local snapshots of the catalogue and wallpaper selection are stored under `~/Library/Application Support/Video Wallpaper/Aerial Backups`. The first automatic snapshot and seven recent ones are retained.

### Windows 10/11 x64 preview

Extract the ZIP and run **Video Wallpaper.exe**. Requires Microsoft Edge WebView2 Runtime and the Explorer desktop. Minimize the panel to keep playing. Closing it stops playback. The wallpaper layer depends on Explorer's window layout, which can change between Windows builds.

### Linux preview

On Debian or Ubuntu with WebKitGTK 4.1, install the downloaded package with `sudo apt install ./video-wallpaper_1.2.0_all.deb`. For the tarball, install Python 3.9+, PyGObject, GTK 3, WebKitGTK 4.1, GStreamer codecs and mpv. Extract it and run `python3 video-wallpaper/app.py`. Minimize to keep playing.

X11 requires a window manager that honors desktop windows. Wayland requires mpvpaper and a compositor supporting wlr-layer-shell. GNOME Wayland is unsupported. Desktop icon managers can cover the player.

## Files and languages

macOS imports copies into `~/Library/Application Support/Video Wallpaper/Media`. Windows and Linux keep file references. Their playlists live in `%LOCALAPPDATA%\Video Wallpaper` and `$XDG_CONFIG_HOME/video-wallpaper` (usually `~/.config/video-wallpaper`).

The system language is used when available. Choose a language in Settings. The [shared catalogue](ui/src/locales.json) covers Arabic, Chinese (Simplified), Dutch, English, French, German, Hindi, Indonesian, Italian, Japanese, Korean, Polish, Portuguese (Brazil), Russian, Spanish, Thai, Turkish, Ukrainian, Uzbek and Vietnamese. Arabic uses a right-to-left layout. Translation corrections are welcome.

## Build and test

Start in the repository root with Node.js 22.18+ and npm. Build the shared interface before building any host.

```sh
(cd ui && npm ci && npm test && npm run build)
```

**macOS** needs Xcode command line tools with the macOS 26 SDK or newer. The desktop player targets macOS 14. Aerial tests use a temporary catalogue.

```sh
(cd macos && swiftc Policy.swift tests/main.swift -o /tmp/vw-policy && /tmp/vw-policy)
(cd macos && swiftc -swift-version 5 AerialDrop/*.swift AerialCache.swift AerialStore.swift tests/StoreTests.swift -o /tmp/vw-store && /tmp/vw-store)
bash macos/build.sh
```

**Windows** uses Go as specified in [go.mod](windows/go.mod), Node and Bash. Cross-compilation is supported.

```sh
(cd windows && bash build.sh && go test ./... && GOOS=windows GOARCH=amd64 go vet ./...)
```

**Linux** uses the Python standard library to build both packages.

```sh
(cd linux && python3 -m unittest -v && python3 build.py)
```

Find packages under `build/`. For a UI change, check the narrowest panel size and Arabic layout. For playback changes, include the host OS, desktop environment and a reproducible test. Keep private clips, catalogue snapshots and credentials out of issues and commits.

## Credits

[MIT](LICENSE) © Pontelis. The macOS converter builds on [AerialDrop](macos/AerialDrop/README.md) by Yap Wei Herng. See [third-party notices](THIRD-PARTY-NOTICES.txt) for shadcn/ui and other dependencies.
