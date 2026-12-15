# Wallpaper video

[Unduh](https://github.com/pontelis/video-wallpaper/releases) · [Semua bahasa](README.md#languages) · [Bangun dari kode sumber](README.md#build-and-test)

Putar video lokal tanpa suara secara berulang di belakang ikon desktop. Tidak perlu akun dan berkas tetap tersimpan di komputer Anda.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## Tambah video

Pilih MP4 dengan kodek H.264. Matikan pergantian otomatis untuk mengulang satu video atau pilih interval antara 1 menit dan 1 jam. Dalam mode baterai lemah, pemutaran dijeda saat daya baterai turun hingga 20% atau kurang.

- **Ganti video** — Mati / 1 / 5 / 10 / 15 / 30 / 60 min
- **Hapus** — Berkas asli akan tetap ada di disk.

## Pengaturan → Sinkronkan layar kunci

Terlihat oleh siapa saja sebelum kunci dibuka.

> Versi 1.2.0 belum menyertakan fitur layar kunci untuk Windows dan Linux. Bangun aplikasi dari kode sumber untuk mencobanya.

### macOS 26–27 · Aerial

Fitur eksperimental ini mengubah latar semua ruang kerja, membuat salinan berdurasi 80 detik, dan mencadangkan pengaturan sebelumnya.

### Windows 10/11 · Gunakan bingkai diam di layar kunci

Layar kunci menampilkan satu gambar diam dari video yang dipilih. Gambar terakhir tetap ditampilkan setelah sinkronisasi dimatikan.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

Di GNOME, aktifkan ekstensi pertama. Di Plasma 6, pilih pengaya kedua dalam pengaturan layar kunci. Periksa pengaturan suara pengaya.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
