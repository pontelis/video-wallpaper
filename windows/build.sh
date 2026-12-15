#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p ../build/windows
cp ../ui/dist/index.html index.html
node resources.mjs
go run github.com/akavel/rsrc@v0.10.2 -manifest VideoWallpaper.manifest -arch amd64 -ico icon.ico -o resources_windows_amd64.syso
GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build -trimpath -ldflags="-s -w -H windowsgui" -o "../build/windows/Video Wallpaper.exe" .
