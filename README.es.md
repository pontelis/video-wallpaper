# Fondo de vídeo

[Descargas](https://github.com/pontelis/video-wallpaper/releases) · [Idiomas](README.md#languages) · [Compilar desde el código fuente](README.md#build-and-test)

Reproduce vídeos locales en bucle y sin sonido detrás de los iconos. Los archivos se quedan en tu equipo y no necesitas una cuenta.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## Añadir vídeos

Elige archivos MP4 con H.264. Desactiva la rotación para repetir un vídeo o fija un intervalo de un minuto a una hora. El ahorro de energía pausa la reproducción al bajar al 20 % de batería o menos sin cargador.

- **Cambiar vídeo** — No / 1 / 5 / 10 / 15 / 30 / 60 min
- **Quitar** — El archivo original se conservará en el disco.

## Ajustes → Sincronizar pantalla de bloqueo

Visible para cualquiera antes de desbloquear.

> Las opciones de bloqueo de Windows y Linux requieren compilar esta rama. La versión 1.2.0 todavía no las incluye.

### macOS 26–27 · Aerial

La opción experimental crea copias de 80 segundos, guarda una copia de los ajustes y cambia el fondo en todos los espacios y monitores.

### Windows 10/11 · Usar un fotograma en la pantalla de bloqueo

Se usa un fotograma fijo del vídeo actual. Al desactivar la sincronización se conserva la última imagen.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

Activa la primera extensión en GNOME o selecciona el segundo complemento para el bloqueo de Plasma 6. Comprueba el volumen del complemento.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
