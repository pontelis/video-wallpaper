"""Run real Gio and KConfig adapters against private, temporary settings."""

import json
import os
import subprocess
import tempfile
from pathlib import Path

from lockscreen import (
    GNOME_SCHEMA,
    GNOME_UUID,
    KDE_PLUGIN,
    GnomeVideo,
    LockSync,
    PlasmaVideo,
)


def check(folder):
    # The settings backend must be isolated before importing gi.repository.
    os.environ.update(
        XDG_CONFIG_HOME=str(folder),
        XDG_DATA_HOME=str(folder),
        GSETTINGS_BACKEND="memory",
        GSETTINGS_SCHEMA_DIR=str(folder),
    )
    (folder / "test.gschema.xml").write_text(f"""
    <schemalist>
      <schema id="org.gnome.shell" path="/org/gnome/shell/">
        <key name="enabled-extensions" type="as"><default>['{GNOME_UUID}']</default></key>
        <key name="disabled-extensions" type="as"><default>[]</default></key>
        <key name="disable-user-extensions" type="b"><default>false</default></key>
      </schema>
      <schema id="{GNOME_SCHEMA}" path="/org/gnome/shell/extensions/live-lockscreen/">
        <key name="background-video-path" type="s"><default>'before.mp4'</default></key>
      </schema>
    </schemalist>
    """)
    subprocess.run(["glib-compile-schemas", "--strict", str(folder)], check=True)
    video = folder / "test # 1.mp4"
    video.touch()
    gnome = LockSync(folder, "GNOME")
    gnome.update(str(video))
    assert GnomeVideo().read() == str(video)
    gnome.update(None)
    assert GnomeVideo().read() == "before.mp4"

    subprocess.run(
        ["kwriteconfig6", *PlasmaVideo.group, "--key", "WallpaperPlugin", KDE_PLUGIN],
        check=True,
    )
    plasma = LockSync(folder, "KDE")
    plasma.update(str(video))
    assert json.loads(PlasmaVideo().read())[0]["filename"] == video.as_uri()
    plasma.update(None)
    assert PlasmaVideo().read() == ""
    PlasmaVideo().write("before")
    plasma.update(str(video))
    PlasmaVideo().write("manual")
    plasma.update(None)
    assert PlasmaVideo().read() == "manual"
    print("GSettings and KConfig round trips passed")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        check(Path(tmp))
