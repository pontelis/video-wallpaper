# Tapeta wideo

[Pobierz](https://github.com/pontelis/video-wallpaper/releases) · [Wszystkie języki](README.md#languages) · [Kompilacja ze źródeł](README.md#build-and-test)

Odtwarzaj lokalne filmy bez dźwięku w pętli pod ikonami pulpitu. Pliki pozostają na komputerze. Konto nie jest wymagane.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## Dodaj filmy

Wybierz plik MP4 z kodekiem H.264. Wyłącz automatyczną zmianę, aby powtarzać jeden film, lub ustaw odstęp od 1 minuty do 1 godziny. W trybie niskiego poziomu baterii odtwarzanie zatrzymuje się przy 20% lub mniej podczas rozładowywania.

- **Zmieniaj film** — Wył. / 1 / 5 / 10 / 15 / 30 / 60 min
- **Usuń** — Oryginalny plik pozostanie na dysku.

## Ustawienia → Synchronizuj ekran blokady

Widoczne dla każdego przed odblokowaniem.

> Wersja 1.2.0 nie obsługuje ekranu blokady w systemach Windows i Linux. Aby wypróbować tę funkcję, skompiluj program ze źródeł.

### macOS 26–27 · Aerial

Ta eksperymentalna opcja zmienia tło we wszystkich przestrzeniach roboczych, tworzy 80-sekundowe kopie i zapisuje kopię zapasową poprzednich ustawień.

### Windows 10/11 · Użyj kadru na ekranie blokady

Na ekranie blokady pojawi się jeden nieruchomy kadr z wybranego filmu. Po wyłączeniu synchronizacji ostatni obraz pozostanie na ekranie.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

W GNOME włącz pierwsze rozszerzenie. W Plasma 6 wybierz drugą wtyczkę w ustawieniach ekranu blokady. Sprawdź ustawienia dźwięku wtyczki.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
