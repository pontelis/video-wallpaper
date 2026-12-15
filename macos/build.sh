#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
dest="${1:-../build/macos}"
app="$dest/Video Wallpaper.app"
mkdir -p "$app/Contents/"{MacOS,Resources} "$dest/obj"
cp Info.plist "$app/Contents/"
cp ../ui/dist/index.html ../ui/src/locales.json "$app/Contents/Resources/"
swiftc Icon.swift -o "$dest/obj/icon"
"$dest/obj/icon" "$dest/obj/Wallpaper.iconset"
iconutil -c icns "$dest/obj/Wallpaper.iconset" -o "$app/Contents/Resources/Wallpaper.icns"
bins=()
for arch in ${ARCHS:-arm64 x86_64}; do
  swiftc -swift-version 5 -Osize -target "$arch-apple-macos14.0" Policy.swift Environment.swift Library.swift Desktop.swift AerialDrop/*.swift Aerial*.swift main.swift -o "$dest/obj/player-$arch"
  bins+=("$dest/obj/player-$arch")
done
lipo -create "${bins[@]}" -output "$app/Contents/MacOS/VideoWallpaper"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict --verbose=2 "$app"
