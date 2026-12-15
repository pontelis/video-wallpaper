# Sfondo video

[Scarica](https://github.com/pontelis/video-wallpaper/releases) · [Lingue](README.md#languages) · [Compila dai sorgenti](README.md#build-and-test)

Riproduci video locali in silenzio e a ciclo continuo dietro le icone del desktop. I file rimangono sul computer. Non serve un account.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## Aggiungi video

Scegli video MP4 con H.264. Disattiva la rotazione per ripetere un solo video oppure imposta un intervallo da un minuto a un’ora. Il risparmio energetico mette in pausa la riproduzione quando la batteria scende al 20% o meno senza alimentazione esterna.

- **Cambia video** — No / 1 / 5 / 10 / 15 / 30 / 60 min
- **Rimuovi** — Il file originale resterà sul disco.

## Impostazioni → Sincronizza schermata di blocco

Visibile a tutti prima dello sblocco.

> La versione 1.2.0 non include le opzioni di blocco per Windows e Linux. Per provarle compila questo ramo.

### macOS 26–27 · Aerial

La funzione sperimentale crea copie di 80 secondi, salva le impostazioni e cambia lo sfondo di tutti gli spazi e monitor.

### Windows 10/11 · Fotogramma sulla schermata di blocco

Viene usato un fotogramma del video corrente. Disattivando la sincronizzazione resta l’ultima immagine.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

Attiva la prima estensione su GNOME o seleziona il secondo componente per la schermata di blocco di Plasma 6. Controlla il volume del componente.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
