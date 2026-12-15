#!/usr/bin/env python3
import json
import locale
import os
import signal
import subprocess
from pathlib import Path

import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
gi.require_version("WebKit2", "4.1")
from engine import Player, Playlist, power_pause
from lockscreen import LockSync, current_backend
from gi.repository import Gdk, Gio, GLib, Gtk, WebKit2

BASE = Path(__file__).resolve().parent
UI = (BASE / "index.html").as_uri()
STRINGS = json.loads((BASE / "locales.json").read_text())


class Wallpaper(Gtk.Application):
    def __init__(self):
        super().__init__(
            application_id="local.video_wallpaper.Player",
            flags=Gio.ApplicationFlags.FLAGS_NONE,
        )
        self.window = self.canvas = None
        self.queue = Playlist(
            Path(GLib.get_user_config_dir()) / "video-wallpaper" / "playlist.json"
        )
        self.backend = current_backend()
        self.lock = (
            LockSync(self.queue.path.parent, self.backend) if self.backend else None
        )
        self.lock_error = False
        self.player = Player()
        self.timer = 0
        self.blocked = ""
        self.saving = power_pause(self.queue.prefs["energy"])
        self.error = ""

    def do_activate(self):
        if self.window:
            self.window.present()
            return
        self.window = Gtk.ApplicationWindow(application=self, title="Video Wallpaper")
        self.window.set_default_size(870, 546)
        self.window.set_size_request(730, 500)
        self.window.set_icon_from_file(str(BASE / "icon.png"))
        self.window.connect("delete-event", lambda *_: self.quit())
        bridge = WebKit2.UserContentManager()
        bridge.connect("script-message-received::host", self.message)
        bridge.register_script_message_handler("host")
        self.view = WebKit2.WebView.new_with_user_content_manager(bridge)
        settings = self.view.get_settings()
        settings.set_property("allow-file-access-from-file-urls", True)
        settings.set_property("media-playback-requires-user-gesture", False)
        self.view.connect("decide-policy", self.policy)
        self.view.connect("context-menu", lambda *_: True)
        self.window.add(self.view)
        self.view.load_uri(UI)
        self.window.show_all()
        GLib.timeout_add(650, self.check)
        GLib.timeout_add_seconds(12, self.battery)
        Gdk.Screen.get_default().connect("monitors-changed", self.reset_monitor)
        for sig in (signal.SIGINT, signal.SIGTERM):
            GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, sig, self.quit)

    def policy(self, view, decision, kind):
        if kind in (
            WebKit2.PolicyDecisionType.NAVIGATION_ACTION,
            WebKit2.PolicyDecisionType.NEW_WINDOW_ACTION,
        ):
            if decision.get_navigation_action().get_request().get_uri() != UI:
                decision.ignore()
                return True
        return False

    def text(self, key):
        code = self.queue.prefs["language"]
        if code == "system":
            code = (locale.getlocale()[0] or "en")[:2]
        return STRINGS.get(code, STRINGS["en"])[key]

    def reset_monitor(self, *args):
        if self.canvas:
            self.player.stop()
            self.canvas.destroy()
            self.canvas = None
        self.update()

    def wayland(self):
        return (
            os.environ.get("XDG_SESSION_TYPE") == "wayland"
            or "Wayland" in Gdk.Display.get_default().__class__.__name__
        )

    def monitor(self):
        display = Gdk.Display.get_default()
        key = self.queue.prefs["display"]
        if key.isdigit() and int(key) < display.get_n_monitors():
            return display.get_monitor(int(key))
        return display.get_primary_monitor() or display.get_monitor(0)

    def battery(self):
        value = power_pause(self.queue.prefs["energy"])
        if value != self.saving:
            self.saving = value
            self.update()
        return True

    def reason(self):
        if self.saving:
            return "saving"
        if self.queue.prefs["hide"] and not self.wayland():
            w = Gdk.Screen.get_default().get_active_window()
            if w and w.get_state() & (
                Gdk.WindowState.FULLSCREEN | Gdk.WindowState.MAXIMIZED
            ):
                if Gdk.Display.get_default().get_monitor_at_window(w) == self.monitor():
                    return "covered"
        return ""

    def surface(self):
        if self.wayland():
            return None
        if not self.canvas:
            gi.require_version("GdkX11", "3.0")
            from gi.repository import GdkX11  # noqa: F401 - registers get_xid on Gdk.Window

            w = self.canvas = Gtk.Window(type=Gtk.WindowType.TOPLEVEL)
            w.set_title("Video Wallpaper Desktop")
            w.set_type_hint(Gdk.WindowTypeHint.DESKTOP)
            w.set_decorated(False)
            w.set_accept_focus(False)
            w.set_focus_on_map(False)
            w.set_keep_below(True)
            w.set_skip_pager_hint(True)
            w.set_skip_taskbar_hint(True)
            w.stick()
            m = self.monitor()
            rect = m.get_geometry()
            w.move(rect.x, rect.y)
            w.set_default_size(rect.width, rect.height)
            w.realize()
            w.get_window().set_pass_through(True)
        self.canvas.show_all()
        return self.canvas.get_window().get_xid()

    def check(self):
        try:
            reason = self.reason()
            if reason != self.blocked and self.player.process:
                self.blocked = reason
                self.player.pause(self.queue.paused or bool(reason))
                self.publish()
            self.player.sync()
        except RuntimeError as e:
            self.error = str(e)
            if self.canvas and not self.player.process:
                self.canvas.hide()
            self.publish()
        return True

    def choose(self):
        d = Gtk.FileChooserNative.new(
            self.text("add"),
            self.window,
            Gtk.FileChooserAction.OPEN,
            self.text("add"),
            self.text("cancel"),
        )
        d.set_select_multiple(True)
        filter_ = Gtk.FileFilter()
        filter_.set_name("MP4 · MOV · M4V · WebM")
        for ext in ("mp4", "mov", "m4v", "webm"):
            for suffix in (ext, ext.upper()):
                filter_.add_pattern("*." + suffix)
        d.add_filter(filter_)
        if d.run() == Gtk.ResponseType.ACCEPT:
            self.queue.add(d.get_filenames())
        d.destroy()

    def message(self, manager, message):
        if self.view.get_uri() != UI:
            return
        action = json.loads(message.get_js_value().to_string())
        kind = action.get("type")
        if kind == "quit":
            self.quit()
            return
        if kind == "import":
            self.choose()
        elif kind == "syncLock" and self.backend:
            self.lock_error = False
            self.queue.prefs["lockBackend"] = (
                self.backend if action.get("value") == 1 else ""
            )
            if not self.queue.prefs["lockBackend"]:
                self.update_lock()
        else:
            self.queue.change(kind, action.get("id"), action.get("value", 0))
        if kind == "display":
            self.reset_monitor()
            return
        if kind == "energy":
            self.saving = power_pause(self.queue.prefs["energy"])
        self.update(persist=kind != "ready")

    def update_lock(self):
        if not self.lock:
            return
        selected = (
            self.queue.current
            if self.queue.prefs["lockBackend"] == self.backend
            else None
        )
        try:
            self.lock.update(selected)
            self.lock_error = False
        except (
            ValueError,
            OSError,
            RuntimeError,
            GLib.Error,
            subprocess.SubprocessError,
        ):
            self.lock_error = True
            self.queue.prefs["lockBackend"] = ""

    def advance(self):
        self.timer = 0
        self.queue.change("next")
        self.update()
        return False

    def update(self, persist=True):
        if self.timer:
            GLib.source_remove(self.timer)
            self.timer = 0
        q = self.queue
        self.error = ""
        try:
            if self.backend and q.prefs["lockBackend"] == self.backend:
                self.update_lock()
            if persist or q.read_only:
                q.save()
            # Rotation also drives the lock plugin if the desktop layer is unavailable.
            if q.seconds and not self.saving and not q.paused and len(q.videos) > 1:
                self.timer = GLib.timeout_add_seconds(q.seconds, self.advance)
            if q.current:
                self.blocked = self.reason()
                self.player.start(
                    q.current,
                    self.surface(),
                    q.paused or bool(self.blocked),
                    q.prefs["fit"],
                )
            else:
                self.player.stop()
                if self.canvas:
                    self.canvas.hide()
        except (RuntimeError, OSError, ValueError) as e:
            if self.canvas:
                self.canvas.hide()
            self.error = str(e)
        self.publish()

    def publish(self):
        q = self.queue
        state = {
            "system": "Linux",
            "items": [
                {"id": p, "title": Path(p).stem, "src": Path(p).as_uri()}
                for p in q.videos
            ],
            "index": q.index,
            "paused": q.paused,
            "seconds": q.seconds,
            "error": self.error,
        }
        state.update(q.prefs, blocked=self.blocked)
        state.pop("lockBackend", None)
        if self.backend:
            state.update(
                lockBackend=self.backend,
                syncLock=q.prefs["lockBackend"] == self.backend,
                lockError=self.lock_error,
            )
        if self.wayland():
            state.pop("hide", None)
        else:
            display = Gdk.Display.get_default()
            state["displays"] = [
                {
                    "id": str(i),
                    "name": str(i + 1)
                    + " · "
                    + (display.get_monitor(i).get_model() or self.text("monitor")),
                }
                for i in range(display.get_n_monitors())
            ]
        self.view.run_javascript(
            "window.wallpaperState(" + json.dumps(state) + ")", None, None, None
        )

    def do_shutdown(self):
        self.player.stop()
        if self.canvas:
            self.canvas.destroy()
        Gtk.Application.do_shutdown(self)


if __name__ == "__main__":
    raise SystemExit(Wallpaper().run(None))
