# Videohintergrund

[Herunterladen](https://github.com/pontelis/video-wallpaper/releases) · [Sprachen](README.md#languages) · [Aus dem Quellcode bauen](README.md#build-and-test)

Lokale Videos laufen stumm in einer Schleife hinter den Desktopsymbolen. Die Dateien bleiben auf dem Gerät. Ein Konto ist nicht erforderlich.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## Videos hinzufügen

Wähle MP4-Dateien mit H.264. Für ein einziges Video schaltest du den Wechsel aus. Sonst kannst du ein Intervall zwischen einer Minute und einer Stunde einstellen. Im Akkubetrieb pausiert der Energiesparmodus die Wiedergabe bei 20 % oder weniger.

- **Videowechsel** — Aus / 1 / 5 / 10 / 15 / 30 / 60 min
- **Entfernen** — Die Originaldatei bleibt auf dem Gerät.

## Einstellungen → Sperrbildschirm synchronisieren

Vor dem Entsperren für alle sichtbar.

> Die Sperrbildschirmoptionen für Windows und Linux fehlen in Version 1.2.0. Zum Testen kannst du diesen Branch selbst bauen.

### macOS 26–27 · Aerial

Die experimentelle Funktion erzeugt 80 Sekunden lange Kopien, sichert die Einstellungen und ändert das Hintergrundbild auf allen Spaces und Bildschirmen.

### Windows 10/11 · Standbild auf dem Sperrbildschirm

Ein Standbild aus dem aktuellen Video dient als Sperrbildschirm. Nach dem Ausschalten bleibt das letzte Bild erhalten.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

Aktiviere die erste Erweiterung für GNOME oder wähle das zweite Modul für den Sperrbildschirm von Plasma 6. Prüfe die Lautstärke des Moduls.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
