"""A local playlist and one mpv process. This module does not require GTK."""

import json
import random
import shutil
import socket
import subprocess
import tempfile
import time
from os import fdopen
from pathlib import Path

PERIODS = (0, 60, 300, 600, 900, 1800, 3600)


def save_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=path.parent)
    try:
        with fdopen(fd, "w") as stream:
            json.dump(data, stream)
        Path(tmp).replace(path)
    finally:
        Path(tmp).unlink(missing_ok=True)


def power_pause(mode, source=Path("/sys/class/power_supply")):
    if not mode:
        return False
    for supply in source.glob("*"):
        try:
            if (supply / "type").read_text().strip() != "Battery":
                continue
            if (supply / "status").read_text().strip() == "Discharging":
                if mode == 2 or 0 <= int((supply / "capacity").read_text()) <= 20:
                    return True
        except (OSError, ValueError):
            continue
    return False


class Playlist:
    def __init__(self, path):
        self.path = Path(path)
        self.read_only = False
        self.videos = []
        self.index = 0
        self.paused = False
        self.seconds = 300
        self.prefs = dict(
            energy=1,
            fit=False,
            hide=True,
            language="system",
            shuffle=False,
            display="auto",
            lockBackend="",
        )
        try:
            config = json.loads(self.path.read_text())
            if not isinstance(config, dict) or not isinstance(
                config.get("files"), list
            ):
                raise ValueError("Unrecognized playlist")
            for key, default in self.prefs.items():
                value = config.get(key)
                if type(value) is type(default) and (
                    key != "energy" or value in (0, 1, 2)
                ):
                    self.prefs[key] = value
            self.add([p for p in config["files"] if isinstance(p, str)])
            if config.get("seconds") in PERIODS:
                self.seconds = config["seconds"]
            active = config.get("selected")
            self.index = self.videos.index(active) if active in self.videos else 0
            if active and active not in self.videos:
                self.prefs["lockBackend"] = ""
        except FileNotFoundError:
            pass
        except (OSError, ValueError):
            self.read_only = True

    @property
    def current(self):
        return self.videos[self.index] if self.videos else None

    def save(self):
        if self.read_only:
            raise OSError("save")
        data = {
            **self.prefs,
            "files": self.videos,
            "selected": self.current,
            "seconds": self.seconds,
        }
        save_json(self.path, data)

    def add(self, names):
        start = len(self.videos)
        for name in names:
            p = Path(name).absolute()
            if (
                p.suffix.lower() in (".mp4", ".mov", ".m4v", ".webm")
                and p.is_file()
                and str(p) not in self.videos
            ):
                self.videos.append(str(p))
        if len(self.videos) > start:
            self.index, self.paused = start, False

    def change(self, kind, item_id=None, value=0):
        if kind in ("hide", "fit", "shuffle"):
            self.prefs[kind] = value == 1
        if kind in ("language", "display") and isinstance(item_id, str):
            self.prefs[kind] = item_id
        if kind == "energy" and value in (0, 1, 2):
            self.prefs[kind] = value
        if kind == "interval" and value in PERIODS:
            self.seconds = value
        if not self.videos:
            return
        if kind == "pause":
            self.paused = not self.paused
        if kind in ("previous", "next"):
            step = 1 if kind == "next" else -1
            if step == 1 and self.prefs["shuffle"] and len(self.videos) > 1:
                step = random.randrange(1, len(self.videos))
            self.index = (self.index + step) % len(self.videos)
            self.paused = False
        if kind == "select" and item_id in self.videos:
            self.index, self.paused = self.videos.index(item_id), False
        if kind == "remove" and item_id in self.videos:
            pos = self.videos.index(item_id)
            self.videos.pop(pos)
            if pos < self.index:
                self.index -= 1
            if self.index >= len(self.videos):
                self.index = 0
            if not self.videos:
                self.paused = False


def arguments(path, ipc, window_id, fit=False):
    scan = "0" if fit else "1"
    if window_id is not None:
        return [
            "mpv",
            "--no-config",
            "--no-audio",
            "--no-osc",
            "--no-osd-bar",
            "--loop-file=inf",
            "--hwdec=auto-safe",
            f"--panscan={scan}",
            "--no-input-default-bindings",
            "--wid=" + str(window_id),
            "--input-ipc-server=" + ipc,
            "--",
            path,
        ]
    return [
        "mpvpaper",
        "-o",
        f"no-audio loop-file=inf hwdec=auto-safe panscan={scan} input-ipc-server="
        + ipc,
        "*",
        path,
    ]


class Player:
    def __init__(self):
        self.process = None
        self.file = None
        self.temp = tempfile.TemporaryDirectory(prefix="vwp-", dir="/tmp")
        self.ipc = str(Path(self.temp.name) / "socket")
        self.pending = None

    def start(self, path, wid, paused, fit=False):
        if not path:
            self.stop()
            return
        if (
            self.file != (path, wid, fit)
            or self.process is None
            or self.process.poll() is not None
        ):
            self.stop()
            cmd = arguments(path, self.ipc, wid, fit)
            if not shutil.which(cmd[0]):
                message = "mpvpaper · wlr-layer-shell" if wid is None else "mpv"
                raise RuntimeError(message)
            self.process = subprocess.Popen(
                cmd, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL
            )
            self.file = (path, wid, fit)
        self.pause(paused)

    def pause(self, paused):
        self.pending = (paused, time.monotonic() + 4)
        self.sync()

    def sync(self):
        if self.process and self.process.poll() is not None:
            self.stop()
            raise RuntimeError("fail")
        if not self.pending:
            return
        paused, until = self.pending
        try:
            with socket.socket(socket.AF_UNIX) as conn:
                conn.settimeout(0.15)
                conn.connect(self.ipc)
                conn.sendall(
                    (
                        json.dumps({"command": ["set_property", "pause", paused]})
                        + "\n"
                    ).encode()
                )
            self.pending = None
        except OSError:
            if time.monotonic() > until:
                self.pending = None
                raise RuntimeError("background")

    def stop(self):
        self.pending = self.file = None
        p, self.process = self.process, None
        if p and p.poll() is None:
            p.terminate()
            try:
                p.wait(timeout=1)
            except subprocess.TimeoutExpired:
                p.kill()
                p.wait()
        Path(self.ipc).unlink(missing_ok=True)
