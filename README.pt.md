# Papel de parede

[Baixar](https://github.com/pontelis/video-wallpaper/releases) · [Idiomas](README.md#languages) · [Compilar o código-fonte](README.md#build-and-test)

Reproduza vídeos locais em loop, sem som, atrás dos ícones da área de trabalho. Os arquivos ficam no seu computador. Não é preciso criar conta.

macOS 14+ · Windows 10/11 x64 + WebView2 · Linux + mpv + WebKitGTK 4.1

## Adicionar vídeos

Escolha arquivos MP4 com H.264. Desative a rotação para repetir um vídeo ou defina um intervalo de um minuto a uma hora. Na bateria, a economia de energia pausa a reprodução quando a carga chega a 20% ou menos.

- **Trocar vídeo** — Desligado / 1 / 5 / 10 / 15 / 30 / 60 min
- **Remover** — O arquivo original continuará no disco.

## Configurações → Sincronizar tela bloqueada

Visível para qualquer pessoa antes do desbloqueio.

> As opções de bloqueio do Windows e do Linux ainda não fazem parte da versão 1.2.0. Compile esta ramificação para testá-las.

### macOS 26–27 · Aerial

A função experimental cria cópias de 80 segundos, salva um backup das configurações e altera o papel de parede de todos os espaços e monitores.

### Windows 10/11 · Usar um quadro na tela bloqueada

A tela bloqueada usa uma imagem fixa do vídeo atual. A última imagem permanece ao desativar a sincronização.

### Linux

1. [GNOME · Live Lock Screen](https://extensions.gnome.org/extension/9419/live-lock-screen/) + `mpv`
2. [KDE Plasma 6 · Smart Video Wallpaper Reborn](https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn) + `kreadconfig6` + `kwriteconfig6`

Ative a primeira extensão no GNOME ou selecione o segundo plugin para a tela bloqueada do Plasma 6. Confira o volume do plugin.

[MIT](LICENSE) · [Contributing](CONTRIBUTING.md)
