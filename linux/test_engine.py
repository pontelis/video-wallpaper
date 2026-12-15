import tempfile
import unittest
from pathlib import Path

from engine import Playlist, arguments


class TestWallpaper(unittest.TestCase):
    def test_playlist(self):
        with tempfile.TemporaryDirectory() as tmp:
            config = Path(tmp) / "config.json"
            queue = Playlist(config)
            paths = [
                Path(tmp) / name for name in ["A.mp4", "горы #2.MP4", "C.webm", "D.txt"]
            ]
            for p in paths:
                p.touch()
            queue.add(paths + paths)
            self.assertEqual(len(queue.videos), 3)
            for i in (1, 2, 0):
                queue.change("next")
                self.assertEqual(queue.index, i)
            queue.change("previous")
            queue.change("interval", value=0)
            queue.change("remove", str(paths[0]))
            queue.save()
            again = Playlist(config)
            self.assertEqual(
                (again.current, again.index, again.seconds), (str(paths[2]), 1, 0)
            )
            again.change("pause")
            self.assertTrue(again.paused)
            self.assertTrue(paths[0].exists())
            again.change("remove", again.current)
            again.change("remove", again.current)
            self.assertIsNone(again.current)

    def test_backends(self):
        for wid, expected in [(21, "mpv"), (None, "mpvpaper")]:
            path = "/tmp/файл (2) $var.mp4"
            args = arguments(path, "/tmp/socket", wid)
            self.assertEqual(args[0], expected)
            self.assertEqual(args[-1], path)
            self.assertIn("no-audio", " ".join(args))

    def test_battery_policy(self):
        from engine import power_pause

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            self.assertFalse(power_pause(2, root))
            battery = root / "BAT0"
            battery.mkdir()
            (battery / "type").write_text("Battery")
            (battery / "status").write_text("Discharging")
            for n in (0, 10, 20, 21, 30, 100):
                (battery / "capacity").write_text(str(n))
                self.assertEqual(power_pause(1, root), n <= 20)
                self.assertTrue(power_pause(2, root))
                self.assertFalse(power_pause(0, root))
            (battery / "status").write_text("Charging")
            self.assertFalse(power_pause(2, root))

    def test_settings(self):
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp) / "test.json"
            q = Playlist(p)
            q.change("language", "uz")
            q.change("energy", value=2)
            q.change("shuffle", value=1)
            q.save()
            self.assertEqual(Playlist(p).prefs, q.prefs)
            self.assertIn("--panscan=0", arguments("a", "b", 123, True))

    def test_preserve_unreadable_playlist(self):
        with tempfile.TemporaryDirectory() as tmp:
            config = Path(tmp) / "playlist.json"
            for value in ("{", "null", "{}", '{"files":null}'):
                config.write_text(value)
                with self.assertRaises(OSError):
                    Playlist(config).save()
                self.assertEqual(config.read_text(), value)
