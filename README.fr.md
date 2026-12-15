# Fond vidéo

[Télécharger](https://github.com/pontelis/video-wallpaper/releases) · [Langues](README.md#languages) · [Compiler les sources](README.md#build-and-test)

Lisez des vidéos locales en boucle et sans son derrière les icônes du bureau. Vos fichiers restent sur votre ordinateur. Aucun compte n’est requis.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## Ajouter des vidéos

Choisissez des fichiers MP4 en H.264. Désactivez la rotation pour répéter une vidéo ou réglez un intervalle d’une minute à une heure. Sur batterie, la lecture se met en pause à 20 % ou moins en mode économie d’énergie.

- **Changer de vidéo** — Non / 1 / 5 / 10 / 15 / 30 / 60 min
- **Retirer** — Le fichier d’origine restera sur le disque.

## Réglages → Synchroniser l’écran verrouillé

Visible par tous avant le déverrouillage.

> Pour tester le verrouillage sous Windows et Linux, compilez cette branche. Ces options ne figurent pas dans la version 1.2.0.

### macOS 26–27 · Aerial

Cette fonction expérimentale crée des copies de 80 secondes, sauvegarde les réglages et remplace le fond de tous les espaces et écrans.

### Windows 10/11 · Image fixe sur l’écran verrouillé

Une image fixe est extraite de la vidéo en cours. La dernière image reste en place après désactivation.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

Activez la première extension sous GNOME ou choisissez le second module pour le verrouillage de Plasma 6. Vérifiez le volume du module.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
