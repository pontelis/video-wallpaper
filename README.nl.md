# Videoachtergrond

[Downloaden](https://github.com/pontelis/video-wallpaper/releases) · [Alle talen](README.md#languages) · [Bouwen vanuit de broncode](README.md#build-and-test)

Speel lokale video's gedempt en in een lus af achter de pictogrammen op je bureaublad. Je hebt geen account nodig en de bestanden blijven op je computer.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## Video’s toevoegen

Kies een MP4 met H.264. Zet automatisch wisselen uit om één video te herhalen of kies een interval van 1 minuut tot 1 uur. In de stand voor een bijna lege accu pauzeert het afspelen bij een acculading van 20% of minder tijdens het ontladen.

- **Video wisselen** — Uit / 1 / 5 / 10 / 15 / 30 / 60 min
- **Verwijder** — Het origineel blijft op de schijf staan.

## Instellingen → Toegangsscherm synchroniseren

Voor iedereen zichtbaar vóór ontgrendeling.

> De functies voor het vergrendelscherm op Windows en Linux ontbreken in versie 1.2.0. Bouw de app vanuit de broncode om ze te testen.

### macOS 26–27 · Aerial

Deze experimentele functie wijzigt de achtergrond van alle werkruimten, maakt kopieën van 80 seconden en bewaart een reservekopie van de vorige instellingen.

### Windows 10/11 · Stilstaand beeld op toegangsscherm

Het vergrendelscherm toont één stilstaand beeld uit de geselecteerde video. Als je synchronisatie uitzet, blijft het laatste beeld staan.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

Schakel in GNOME de eerste uitbreiding in of selecteer in Plasma 6 de tweede plug-in voor het vergrendelscherm. Controleer de geluidsinstellingen van de plug-in.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
