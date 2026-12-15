# Video duvar kâğıdı

[İndir](https://github.com/pontelis/video-wallpaper/releases) · [Tüm diller](README.md#languages) · [Kaynak koddan derle](README.md#build-and-test)

Bilgisayarınızdaki videoları masaüstü simgelerinin arkasında sessiz ve sürekli oynatın. Hesap gerekmez ve dosyalarınız cihazınızda kalır.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## Video ekle

H.264 kodlu bir MP4 seçin. Aynı videoyu tekrarlamak için otomatik geçişi kapatın veya 1 dakika ile 1 saat arasında bir aralık seçin. Düşük pil modunda şarj %20 veya altına indiğinde oynatma duraklar.

- **Videoyu değiştir** — Kapalı / 1 / 5 / 10 / 15 / 30 / 60 min
- **Kaldır** — Orijinal dosya diskte kalacak.

## Ayarlar → Kilit ekranını eşitle

Kilit açılmadan önce herkes görebilir.

> Windows ve Linux için kilit ekranı desteği 1.2.0 sürümünde yoktur. Denemek için kaynak koddan derleyin.

### macOS 26–27 · Aerial

Bu deneysel seçenek tüm çalışma alanlarının arka planını değiştirir, 80 saniyelik kopyalar oluşturur ve önceki ayarları yedekler.

### Windows 10/11 · Kilit ekranında sabit kare kullan

Seçili videodan tek bir sabit kare alınır. Eşitlemeyi kapattığınızda son görüntü kalır.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

GNOME'da ilk eklentiyi etkinleştirin veya Plasma 6'nın kilit ekranı ayarlarında ikinci eklentiyi seçin. Eklentinin ses düzeyini kontrol edin.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
