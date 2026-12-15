#!/usr/bin/env python3
"""Build a Debian package and a standalone folder without a host dependency on dpkg."""

import tarfile
from io import BytesIO
from pathlib import Path

root = Path(__file__).resolve().parents[1]
out = root / "build/linux"
out.mkdir(parents=True, exist_ok=True)
name = "video-wallpaper"
desktop = b"""[Desktop Entry]
Type=Application
Name=Video Wallpaper
Name[ru]=\xd0\x92\xd0\xb8\xd0\xb4\xd0\xb5\xd0\xbe\xd0\xbe\xd0\xb1\xd0\xbe\xd0\xb8
Exec=/usr/bin/video-wallpaper
Icon=video-wallpaper
Categories=Utility;GTK;
Terminal=false
"""
launcher = b'#!/bin/sh\nexec /usr/bin/python3 /usr/share/video-wallpaper/app.py "$@"\n'
control = b"""Package: video-wallpaper
Version: 1.3.0
Section: utils
Priority: optional
Architecture: all
Maintainer: Pontelis <348170372+wasborntowin@users.noreply.github.com>
Depends: python3 (>= 3.9), python3-gi, gir1.2-gtk-3.0, gir1.2-webkit2-4.1, mpv
Recommends: gstreamer1.0-libav, gstreamer1.0-plugins-good
Suggests: mpvpaper
Description: Play local videos as a muted desktop wallpaper
 Local MP4 playlists for X11 with mpv. A compatible Wayland
 compositor additionally requires mpvpaper and wlr-layer-shell.
"""


def tgz(entries):
    buf = BytesIO()
    with tarfile.open(mode="w:gz", fileobj=buf, format=tarfile.GNU_FORMAT) as archive:
        for path, (blob, mode) in entries.items():
            meta = tarfile.TarInfo("./" + path)
            meta.size, meta.mode = len(blob), mode
            meta.uname = meta.gname = "root"
            archive.addfile(meta, BytesIO(blob))
    return buf.getvalue()


files = {
    dst: ((root / src).read_bytes(), 0o755 if dst == "app.py" else 0o644)
    for dst, src in {
        "LICENSE": "LICENSE",
        "locales.json": "ui/src/locales.json",
        "app.py": "linux/app.py",
        "lockscreen.py": "linux/lockscreen.py",
        "engine.py": "linux/engine.py",
        "index.html": "ui/dist/index.html",
        "icon.png": "assets/icon.png",
        "THIRD-PARTY-NOTICES.txt": "THIRD-PARTY-NOTICES.txt",
    }.items()
}
data = {"usr/share/" + name + "/" + k: v for k, v in files.items()}
data.update(
    {
        "usr/bin/" + name: (launcher, 0o755),
        "usr/share/applications/" + name + ".desktop": (desktop, 0o644),
        "usr/share/icons/hicolor/256x256/apps/" + name + ".png": files["icon.png"],
        "usr/share/doc/" + name + "/copyright": (
            files["LICENSE"][0] + b"\n" + files["THIRD-PARTY-NOTICES.txt"][0],
            0o644,
        ),
    }
)
deb = bytearray(b"!<arch>\n")
for label, body in [
    ("debian-binary", b"2.0\n"),
    ("control.tar.gz", tgz({"control": (control, 0o644)})),
    ("data.tar.gz", tgz(data)),
]:
    header = f"{label:<16}{0:<12}{0:<6}{0:<6}{'100644':<8}{len(body):<10}`\n".encode()
    assert len(header) == 60
    deb += header + body + (b"\n" if len(body) % 2 else b"")
(out / "video-wallpaper_1.3.0_all.deb").write_bytes(deb)
for guide in [*sorted(root.glob("README*.md")), root / "CONTRIBUTING.md", root / "AGENTS.md"]:
    files[guide.name] = (guide.read_bytes(), 0o644)
files["assets/icon.png"] = files["icon.png"]
(out / "Video-Wallpaper-Linux.tar.gz").write_bytes(
    tgz({name + "/" + k: v for k, v in files.items()})
)
