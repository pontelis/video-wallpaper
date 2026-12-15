"""Opt-in adapters for video plugins already selected in the user's session."""

import json
import os
import shutil
import subprocess
from pathlib import Path

from engine import save_json

GNOME_UUID = "live-lockscreen@nick-redwill"
GNOME_SCHEMA = "org.gnome.shell.extensions.live-lockscreen"
KDE_PLUGIN = "luisbocanegra.smart.video.wallpaper.reborn"


def current_backend():
    desktops = os.environ.get("XDG_CURRENT_DESKTOP", "").upper().split(":")
    if "GNOME" in desktops:
        return "GNOME"
    if "KDE" in desktops and os.environ.get("KDE_SESSION_VERSION", "6") == "6":
        return "KDE"
    return None


class GnomeVideo:
    key = "background-video-path"

    def __init__(self):
        from gi.repository import Gio, GLib

        default = Gio.SettingsSchemaSource.get_default()
        if not default or not default.lookup("org.gnome.shell", True):
            raise RuntimeError("GNOME Shell unavailable")
        shell = Gio.Settings.new("org.gnome.shell")
        if (
            GNOME_UUID not in shell.get_strv("enabled-extensions")
            or shell.get_boolean("disable-user-extensions")
            or GNOME_UUID in shell.get_strv("disabled-extensions")
        ):
            raise RuntimeError("Live Lock Screen is disabled")
        schema = default.lookup(GNOME_SCHEMA, True)
        for base in [GLib.get_user_data_dir(), *GLib.get_system_data_dirs()]:
            folder = Path(base) / "gnome-shell/extensions" / GNOME_UUID / "schemas"
            if (folder / "gschemas.compiled").is_file():
                source = Gio.SettingsSchemaSource.new_from_directory(
                    str(folder), default, False
                )
                schema = source.lookup(GNOME_SCHEMA, False)
                break
        if not schema or not schema.has_key(self.key):
            raise RuntimeError("Missing Live Lock Screen schema")
        self.settings = Gio.Settings.new_full(schema, None, None)

    def read(self):
        return self.settings.get_string(self.key)

    def write(self, value):
        if not self.settings.set_string(self.key, value):
            raise RuntimeError("Read-only setting")

    @staticmethod
    def encode(path):
        return str(path)


class PlasmaVideo:
    group = ["--file", "kscreenlockerrc", "--group", "Greeter"]
    config = group + [
        "--group",
        "Wallpaper",
        "--group",
        KDE_PLUGIN,
        "--group",
        "General",
        "--key",
        "VideoUrls",
    ]

    def __init__(self):
        if not (shutil.which("kreadconfig6") and shutil.which("kwriteconfig6")):
            raise RuntimeError("KConfig 6 tools unavailable")
        if self._read(self.group + ["--key", "WallpaperPlugin"]) != KDE_PLUGIN:
            raise RuntimeError(
                "Select Smart Video Wallpaper Reborn for the lock screen"
            )

    @staticmethod
    def _read(args):
        return subprocess.check_output(
            ["kreadconfig6", *args], text=True, timeout=2
        ).removesuffix("\n")

    def read(self):
        return self._read(self.config)

    def write(self, value):
        # Restore an absent key using the plugin's own default.
        tail = ["--", value] if value else ["--delete"]
        subprocess.run(["kwriteconfig6", *self.config, *tail], check=True, timeout=2)

    @staticmethod
    def encode(path):
        return json.dumps(
            [{"filename": path.as_uri(), "enabled": True}], separators=(",", ":")
        )


class LockSync:
    """Restore only the setting we last wrote. Never overwrite a manual change."""

    def __init__(self, folder, backend, adapter=None):
        self.journal = folder / ("lock-" + backend + ".json")
        self.adapter = adapter or {"GNOME": GnomeVideo, "KDE": PlasmaVideo}[backend]
        self.last = None

    def update(self, selected):
        if not selected and not self.journal.exists():
            self.last = None
            return
        if selected and selected == self.last:
            return
        plugin = self.adapter()
        current = plugin.read()
        original = current
        saved = None
        if self.journal.exists():
            saved = json.loads(self.journal.read_text())
            if not isinstance(saved, dict) or not all(
                isinstance(saved.get(k), str) for k in ("previous", "written")
            ):
                raise ValueError("Invalid lock settings backup")
            if current != saved["written"]:
                self.journal.unlink()
                self.last = None
                if selected:
                    raise RuntimeError("External wallpaper change")
                return
            original = saved["previous"]
        if not selected:
            if current != original:
                plugin.write(original)
            self.journal.unlink()
            self.last = None
            return
        path = Path(selected)
        if not path.is_absolute() or not path.is_file():
            raise ValueError("Local video unavailable")
        target = plugin.encode(path)
        save_json(self.journal, {"previous": original, "written": target})
        if target != current:
            try:
                plugin.write(target)
            except Exception:
                # A failed rotation must not discard the original restore point.
                if plugin.read() == current:
                    if saved is None:
                        self.journal.unlink()
                    else:
                        save_json(self.journal, saved)
                raise
        self.last = selected
