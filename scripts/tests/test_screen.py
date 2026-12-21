import re
import tempfile
import threading
import unittest
from pathlib import Path
from unittest import mock

from support import SCRIPTS, load

screen = load("screen.py")
INSTALLED = f"{screen.INSTALLED_APP}/Contents/MacOS/Merrylights"


class CopiesTests(unittest.TestCase):
    def test_finds_every_copy_on_the_screen(self):
        listing = f"""  101 {INSTALLED}
  202 /work/.build/xcode/Build/Products/Debug/Merrylights.app/Contents/MacOS/Merrylights --isolated cat
  303 /usr/bin/python3 scripts/e2e-tests.py
"""
        self.assertEqual([pid for pid, _ in screen.copies(listing)], [101, 202])

    def test_a_command_that_only_names_the_app_isnt_a_copy(self):
        listing = f"""  101 tail -f {INSTALLED}
  202 /usr/bin/lldb {INSTALLED}
  303 /Users/someone/My Builds/Merrylights.app/Contents/MacOS/Merrylights
"""
        self.assertEqual([pid for pid, _ in screen.copies(listing)], [303])

    def test_a_copy_that_draws_off_the_screen_doesnt_count(self):
        listing = "\n".join(
            f"  {pid} /work/Debug/Merrylights.app/Contents/MacOS/Merrylights {flag} /tmp/out"
            for pid, flag in enumerate(screen.OFF_SCREEN, start=1)
        )
        self.assertEqual(screen.copies(listing), [])

    def test_waits_for_the_guard_that_restores_the_wallpaper(self):
        app = f"  101 {INSTALLED}"
        guard = f"  202 {INSTALLED} {screen.GUARD} /work/Merrylights.app/Contents/Extensions/MerrylightsWallpaper.appex"
        self.assertEqual(screen.guards(f"{app}\n{guard}"), [202])
        with (
            mock.patch.object(screen, "processes", side_effect=[guard, app]) as processes,
            mock.patch.object(screen.time, "sleep"),
        ):
            screen.wait_for_guards(60)
        self.assertEqual(processes.call_count, 2)
        with mock.patch.object(screen, "processes", return_value=guard), self.assertRaises(screen.ScreenError):
            screen.wait_for_guards(0)

    def test_every_flag_that_draws_off_the_screen_is_known(self):
        snapshots = (SCRIPTS.parent / "Sources/Merrylights/App/Snapshots.swift").read_text()
        guard = (SCRIPTS.parent / "Sources/Merrylights/Features/NightWallpaper/WallpaperGuard.swift").read_text()
        flags = re.findall(r'firstIndex\(of: "(--[a-z]+)"\)', snapshots) + re.findall(r'flag = "(--[a-z-]+)"', guard)
        self.assertEqual(set(flags), set(screen.OFF_SCREEN))

    def test_tells_the_installed_app_from_a_build(self):
        self.assertTrue(screen.is_installed(INSTALLED))
        self.assertFalse(screen.is_installed("/work/Debug/Merrylights.app/Contents/MacOS/Merrylights"))


class LockTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.path = Path(folder.name) / "screen.lock"

    def test_a_second_holder_waits_and_then_gives_up_naming_the_first(self):
        taken = threading.Event()
        release = threading.Event()

        def hold():
            with screen.lock("first", path=self.path):
                taken.set()
                release.wait()

        thread = threading.Thread(target=hold)
        thread.start()
        taken.wait()
        try:
            with mock.patch.object(screen, "POLL_SECONDS", 0.01), self.assertRaisesRegex(screen.ScreenError, "first"):
                with screen.lock("second", wait=0.05, path=self.path):
                    pass
        finally:
            release.set()
            thread.join()

    def test_the_lock_is_free_again_after_the_block(self):
        with screen.lock("first", path=self.path):
            pass
        with screen.lock("second", wait=0, path=self.path):
            self.assertIn("second", self.path.read_text())
