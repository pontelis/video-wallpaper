# 動画壁紙

[ダウンロード](https://github.com/pontelis/video-wallpaper/releases) · [言語一覧](README.md#languages) · [ソースからビルド](README.md#build-and-test)

デスクトップのアイコンの背後でローカル動画を無音で繰り返し再生します。アカウントは不要で、ファイルは端末に残ります。

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## 動画を追加

H.264 の MP4 ファイルを選びます。1 本だけ繰り返すには切り替えをオフにします。自動切り替えは 1 分から 1 時間まで設定できます。省電力モードではバッテリー駆動中に残量が 20% 以下になると再生を一時停止します。

- **動画の切り替え** — オフ / 1 / 5 / 10 / 15 / 30 / 60 min
- **削除** — 元のファイルはディスクに残ります。

## 設定 → ロック画面を同期

ロック解除前に誰でも見ることができます。

> Windows / Linux · [v1.3.0+](https://github.com/pontelis/video-wallpaper/releases/tag/v1.3.0)

### macOS 26–27 · Aerial

試験的な機能です。80 秒のコピーを作り、設定をバックアップして、すべての操作スペースとディスプレイの壁紙を変更します。

### Windows 10/11 · ロック画面に静止画を使う

再生中の動画から静止画を切り出します。同期をオフにしても最後の画像は残ります。

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

GNOME では最初の拡張機能を有効にします。Plasma 6 ではロック画面の設定で 2 番目のプラグインを選びます。音量も確認してください。

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
