<p align="center"><img src="assets/icon.png" width="88" alt=""></p>

# Video Wallpaper

Play a local video behind your desktop icons. Choose one clip, rotate a playlist or shuffle without repeating the current track. The controls use React and shadcn/ui in the system web view.

[Download builds](https://github.com/pontelis/video-wallpaper/releases) · [Contribute](CONTRIBUTING.md) · [MIT license](LICENSE)

## Languages

[Русский](README.ru.md) · [O‘zbekcha](README.uz.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [Italiano](README.it.md) · [Português (Brasil)](README.pt.md) · [简体中文](README.zh.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Türkçe](README.tr.md) · [Polski](README.pl.md) · [Українська](README.uk.md) · [Nederlands](README.nl.md) · [Bahasa Indonesia](README.id.md) · [Tiếng Việt](README.vi.md) · [العربية](README.ar.md) · [हिन्दी](README.hi.md) · [ไทย](README.th.md)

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
| Monitor selection | All displays or one | One | One on X11. Wayland targets all outputs |
| Pause when covered | Window occlusion | Full-screen foreground window | Maximized or full-screen foreground window on X11 |
| Pause by foreground app | Yes | — | — |
| Lock screen sync | Experimental Aerial video on macOS 26–27 | Optional still frame | Video with a GNOME or Plasma 6 plugin |

### macOS 14 and later

Unzip the universal app and move it to Applications. Preview builds have an ad hoc signature and are not notarized. If Gatekeeper blocks a download, build from source locally. Close the panel to keep playback running. Reopen it from the menu bar or launch the app again. **Quit** stops playback and unregisters the login item.

**Settings → Display → All displays** plays the same video in sync on every connected desktop. When you upgrade from 1.2.0, the previous **Automatic** setting now includes external displays. Select a specific monitor before connecting a projector if you only want video on one screen. A pinned monitor keeps its selection while disconnected. The player waits for it to return.

With **Pause when covered** on, the video keeps playing as long as any selected desktop is visible. Once all are fully covered for two seconds, playback pauses. Uncovering either desktop resumes playback unless manual pause, power saving or another pause rule is active.

**Match Mission Control background** sets a still frame as the system desktop picture to reduce flashes during transitions. In All displays mode the still targets the built-in display or the first available display. Turning it off attempts to restore the previous image on the current display and Space. Other Spaces can retain that frame. This option is hidden when lock screen sync is enabled.

#### Optional Aerial integration

On macOS 26 and 27, enable **Settings → Sync lock screen** to prepare the library and future imports in the background. Supported H.264 and HEVC clips are cropped to 16:9, looped or trimmed to 80 seconds and encoded at 30 fps in HEVC Main 10, up to 4K. This requires a compatible encoder. Allow several hundred MB per clip. Conversion runs one clip at a time and waits during power saving. The original desktop video can play immediately.

The lock icon indicates the selected system wallpaper. Manual changes and timed rotation use the same selection. If a clip is still encoding, the previous wallpaper stays in place. Select a failed item again to retry.

**This feature uses private macOS file formats.** It adds entries to the user Aerial catalogue, changes the linked desktop and idle wallpaper for all Spaces and displays, and restarts the current user's wallpaper services. This can cause a brief transition. A system update may reset the selection or break compatibility. The system controls animation timing, the password prompt and display sleep. The app does not change authentication, FileVault or the pre-boot login screen.

If the selected copy disappears from the app library and another clip is available, the app disables Aerial sync and Mission Control matching before playing the fallback. Select a new clip and re-enable the desired option.

Turning sync off stops future updates and keeps the last system wallpaper. Choose another wallpaper through System Settings to change it. Removing clips clears their app cache. Published Aerial copies stay in the macOS catalogue and can remain visible on the lock screen. Local snapshots of the catalogue and wallpaper selection are stored under `~/Library/Application Support/Video Wallpaper/Aerial Backups`. The first automatic snapshot and seven recent ones are retained.

### Windows 10/11 x64 preview

Extract the ZIP and run **Video Wallpaper.exe**. Requires Microsoft Edge WebView2 Runtime and the Explorer desktop. Minimize the panel to keep playing. Closing it stops playback. The wallpaper layer depends on Explorer's window layout, which can change between Windows builds.

**Use a still frame on the lock screen** is off by default. With this option enabled, a change of clip extracts one image near the start of the file. A local Windows PowerShell 5.1 helper uses [MediaComposition](https://learn.microsoft.com/en-us/uwp/api/windows.media.editing.mediacomposition.getthumbnailasync) and the [LockScreen image API](https://learn.microsoft.com/en-us/uwp/api/windows.system.userprofile.lockscreen.setimagestreamasync). The picture can be seen by anyone before unlock. Disabling sync stops future changes and leaves the last image in place. Use Windows Personalization to choose another image or re-enable Spotlight. Local policies and codecs can prevent the update. Windows controls whether the picture also appears at sign-in.

### Linux preview

On Debian or Ubuntu with WebKitGTK 4.1, install the downloaded package with `sudo apt install ./video-wallpaper_1.2.0_all.deb`. For the tarball, install Python 3.9+, PyGObject, GTK 3, WebKitGTK 4.1, GStreamer codecs and mpv. Extract it and run `python3 video-wallpaper/app.py`. Minimize to keep playing.

X11 requires a window manager that honors desktop windows. Wayland requires mpvpaper and a compositor supporting wlr-layer-shell. The desktop layer does not support GNOME Wayland. Desktop icon managers can cover the player.

#### Optional Linux lock screen video

The app can pass the selected local file to an existing lock screen plugin. The plugin controls playback, audio and visibility during password entry. Use clips suitable for public display and check the plugin’s audio settings first. This is independent of the desktop layer and does not change the login manager.

1. On GNOME, install and enable [Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) and install mpv. On KDE Plasma 6, install [Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn), select it for **Screen Locking → Appearance**, and make sure `kreadconfig6` and `kwriteconfig6` are installed.
2. In Video Wallpaper, enable **Settings → Sync lock screen**. Select a video or let the timer advance. The plugin reads the updated source at the next lock. The app does not install or activate extensions.
3. To restore the previous plugin source, disable sync while the plugin is available. The app keeps a small settings backup in its configuration directory and leaves a newer manual choice alone. A missing plugin or a conflicting manual edit stops synchronization. Re-enable it after resolving the issue.

The Windows and Linux lock options are experimental. The v1.2.0 download predates them. Use a build from this source to test them.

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
(cd macos && swiftc Policy.swift Environment.swift Library.swift tests/main.swift -o /tmp/vw-policy && /tmp/vw-policy)
(cd macos && swiftc -swift-version 5 Desktop.swift tests/Displays.swift -o /tmp/vw-displays && /tmp/vw-displays)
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

## Contributing

See the [contribution guide](CONTRIBUTING.md) for development, testing and translation instructions and [AGENTS.md](AGENTS.md) for coding assistant guidance.

## Credits

[MIT](LICENSE) © Pontelis. The macOS converter builds on [AerialDrop](macos/AerialDrop/README.md) by Yap Wei Herng. See [third-party notices](THIRD-PARTY-NOTICES.txt) for shadcn/ui and other dependencies.
