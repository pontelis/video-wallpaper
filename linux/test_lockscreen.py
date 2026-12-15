import json
import tempfile
import unittest
from pathlib import Path

from lockscreen import GnomeVideo, LockSync, PlasmaVideo


class LockTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        self.a = self.folder / 'данные #1 "test".mp4'
        self.b = self.folder / "b.mp4"
        self.a.touch()
        self.b.touch()
        self.setting = "prior"
        self.writes = []

    def read(self):
        return self.setting

    def write(self, value):
        self.writes.append(value)
        self.setting = value

    encode = staticmethod(GnomeVideo.encode)

    def make_sync(self):
        return LockSync(self.folder, "GNOME", lambda: self)

    def test_rotate_restore_relaunch(self):
        sync = self.make_sync()
        sync.update(None)
        sync.update(self.a)
        sync.update(self.a)
        self.make_sync().update(self.b)
        self.make_sync().update(None)
        self.assertEqual(self.writes, [str(self.a), str(self.b), "prior"])

    def test_prefer_manual_selection(self):
        sync = self.make_sync()
        sync.update(self.a)
        self.setting = "user selection"
        with self.assertRaises(RuntimeError):
            sync.update(self.b)
        sync.update(None)
        self.assertEqual(self.setting, "user selection")

    def test_kde_local_uri(self):
        encoded = json.loads(PlasmaVideo.encode(self.a))
        self.assertEqual(encoded, [{"enabled": True, "filename": self.a.as_uri()}])

    def test_invalid_clip_leaves_config_alone(self):
        with self.assertRaises(ValueError):
            self.make_sync().update(self.folder / "absent.mp4")
        self.assertEqual(self.writes, [])

    def test_failed_rotation_preserves_restore_point(self):
        from unittest.mock import patch

        sync = self.make_sync()
        sync.update(self.a)
        with patch.object(self, "write", side_effect=OSError):
            with self.assertRaises(OSError):
                sync.update(self.b)
        self.make_sync().update(None)
        self.assertEqual(self.setting, "prior")
