#!/usr/bin/env bash
# Run under xvfb-run and dbus-run-session with GTK, WebKitGTK, ffmpeg and mpv.
set -euo pipefail
dir=$(mktemp -d)
export XDG_CONFIG_HOME="$dir/config" XDG_SESSION_TYPE=x11 GDK_BACKEND=x11
export LIBGL_ALWAYS_SOFTWARE=1
pid=""
cleanup() {
  if [[ -n "$pid" ]]; then
    kill -TERM "$pid" 2>/dev/null || true
    wait "$pid" || true
  fi
  rm -rf "$dir"
}
trap cleanup EXIT
tar xzf ../build/linux/Video-Wallpaper-Linux.tar.gz -C "$dir"
mkdir -p "$XDG_CONFIG_HOME/video-wallpaper"
ffmpeg -v error -f lavfi -i testsrc2=size=320x180:rate=24 -t 2 -c:v libx264 -pix_fmt yuv420p "$dir/test.mp4"
printf '{"files":["%s/test.mp4"]}\n' "$dir" > "$XDG_CONFIG_HOME/video-wallpaper/playlist.json"
cp "$XDG_CONFIG_HOME/video-wallpaper/playlist.json" "$dir/before.json"
/usr/bin/python3 "$dir/video-wallpaper/app.py" &
pid=$!
# The player is created only after the web panel sends its ready message.
for attempt in {1..30}; do
  if ! kill -0 "$pid" 2>/dev/null; then exit 1; fi
  if pgrep -P "$pid" -x mpv > /dev/null; then
    sleep 3
    player=$(pgrep -P "$pid" -x mpv)
    grep -Fzxq -- "$dir/test.mp4" "/proc/$player/cmdline"
    # The initial ready message must not rewrite a playlist on disk.
    cmp "$dir/before.json" "$XDG_CONFIG_HOME/video-wallpaper/playlist.json"
    echo "WebKitGTK panel and mpv running under X11"
    exit 0
  fi
  sleep 1
done
echo "Player did not start" >&2
exit 1
