import contextlib
import re
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from support import SCRIPTS, load

e2e_tests = load("e2e-tests.py")
ROOT = SCRIPTS.parent


class IsolationTests(unittest.TestCase):
    """The clean-up finds what the tested build leaves behind only while the names agree."""

    def test_the_tests_run_a_build_with_the_domain_the_clean_up_deletes(self):
        apps = self.app_bundle_identifiers()
        self.assertEqual(apps["DebugEndToEnd"], e2e_tests.TESTED_DOMAIN)
        self.assertNotEqual(apps["Release"], e2e_tests.TESTED_DOMAIN, "The tests would use the installed app's")
        scheme = (ROOT / "Merrylights.xcodeproj/xcshareddata/xcschemes/MerrylightsUITests.xcscheme").read_text()
        self.assertIn('<TestAction\n      buildConfiguration = "DebugEndToEnd"', scheme)
        self.assertIn('"\\(domain).isolated.\\($0)"', self.isolation())

    def test_the_folder_matches_the_app(self):
        self.assertIn(f'"{e2e_tests.ISOLATED_FOLDER.name}/\\($0)"', self.isolation())

    def test_the_look_of_the_wallpaper_is_where_the_app_writes_it(self):
        look = e2e_tests.WALLPAPER_LOOK
        project = (ROOT / "Merrylights.xcodeproj/project.pbxproj").read_text()
        self.assertIn(f"PRODUCT_BUNDLE_IDENTIFIER = {look.stem.removeprefix('Look ')};", project.replace('"', ""))
        files = (ROOT / "Sources/Merrylights/Features/NightWallpaper/NightWallpaperFiles.swift").read_text()
        self.assertIn('"Look \\(provider).json"', files)

    def app_bundle_identifiers(self) -> dict[str, str]:
        """The app's bundle identifier in each build configuration."""
        project = (ROOT / "Merrylights.xcodeproj/project.pbxproj").read_text()
        blocks = re.findall(r"isa = XCBuildConfiguration;(.*?)name = (\w+);", project, re.S)
        return {
            name: re.search(r"PRODUCT_BUNDLE_IDENTIFIER = ([\w.]+);", settings).group(1)
            for settings, name in blocks
            if "INFOPLIST_FILE = Info.plist;" in settings
        }

    def isolation(self) -> str:
        return (ROOT / "Sources/Merrylights/Infrastructure/Isolation/Isolation.swift").read_text()


class FirstLaunchTests(unittest.TestCase):
    """The tests leave out the first launch with the key the app reads."""

    def test_the_tests_skip_the_first_launch_with_the_app_s_key(self):
        app = (ROOT / "Sources/Merrylights/App/AppDelegate.swift").read_text()
        key = re.search(r'hasLaunchedKey = "(\w+)"', app)
        self.assertIsNotNone(key, "AppDelegate has no hasLaunchedKey")
        support = (ROOT / "Tests/MerrylightsUITests/Support.swift").read_text()
        self.assertIn(f'"-{key.group(1)}", "YES"', support)


class CleanUpTests(unittest.TestCase):
    def test_deletes_the_tested_build_s_settings_and_files_and_keeps_the_installed_app_s(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        preferences = Path(folder.name) / "Preferences"
        preferences.mkdir()
        tested = preferences / f"{e2e_tests.TESTED_DOMAIN}.plist"
        isolated = preferences / f"{e2e_tests.ISOLATED_DOMAINS}cat.plist"
        app = preferences / "dev.remshams.merrylights.plist"
        for settings in (tested, isolated, app):
            settings.touch()
        look = Path(folder.name) / "look.json"
        look.touch()
        files = Path(folder.name) / "Merrylights Isolated"
        (files / "cat").mkdir(parents=True)
        with (
            mock.patch.object(e2e_tests, "PREFERENCES", preferences),
            mock.patch.object(e2e_tests, "ISOLATED_FOLDER", files),
            mock.patch.object(e2e_tests, "WALLPAPER_LOOK", look),
            mock.patch.object(e2e_tests.subprocess, "run") as run,
        ):
            e2e_tests.clean_up()
        self.assertFalse(tested.exists())
        self.assertFalse(isolated.exists())
        self.assertTrue(app.exists())
        self.assertFalse(files.exists())
        self.assertFalse(look.exists())
        self.assertEqual(
            [call.args[0][2] for call in run.call_args_list],
            [e2e_tests.TESTED_DOMAIN, f"{e2e_tests.ISOLATED_DOMAINS}cat"])


class RunTestsTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.log = Path(folder.name) / "e2e-tests.log"

    def run_with(self, output: str, code: int = 0) -> bool:
        def xcodebuild(command, stdout, **_):
            self.command = command
            stdout.write(output)
            return subprocess.CompletedProcess(command, code)

        with (
            mock.patch.object(e2e_tests, "LOG", self.log),
            mock.patch.object(e2e_tests, "RESULTS", Path(self.log.parent) / "results"),
            mock.patch.object(e2e_tests.subprocess, "run", side_effect=xcodebuild),
            mock.patch("builtins.print"),
        ):
            return e2e_tests.run_tests()

    def test_passes_when_the_tests_ran_and_passed(self):
        self.assertTrue(self.run_with("\t Executed 9 tests, with 0 failures (0 unexpected) in 117.9 seconds\n"))
        self.assertIn("-configuration DebugEndToEnd", " ".join(self.command))

    def test_fails_when_no_test_ran(self):
        self.assertFalse(self.run_with("\t Executed 0 tests, with 0 failures (0 unexpected) in 0.0 seconds\n"))
        self.assertFalse(self.run_with("** TEST SUCCEEDED **\n"))

    def test_fails_when_xcodebuild_fails(self):
        self.assertFalse(self.run_with("\t Executed 9 tests, with 1 failure (0 unexpected) in 117.9 seconds\n", 65))


class TestedCopiesTests(unittest.TestCase):
    def test_only_the_isolated_copies_are_tested_ones(self):
        copies = [
            (101, "/work/Debug/Merrylights.app/Contents/MacOS/Merrylights --isolated cat -hasLaunched YES"),
            (202, "/work/Debug/Merrylights.app/Contents/MacOS/Merrylights"),
        ]
        with mock.patch.object(e2e_tests, "other_copies", return_value=copies):
            self.assertEqual(e2e_tests.tested_copies(), [101])

    def test_a_copy_that_ignores_the_request_to_quit_is_killed(self):
        left = [[101], [101], []]
        with (
            mock.patch.object(e2e_tests, "tested_copies", side_effect=left),
            mock.patch.object(e2e_tests, "QUIT_SECONDS", 0),
            mock.patch.object(e2e_tests.time, "sleep"),
            mock.patch.object(e2e_tests.os, "kill") as kill,
            mock.patch.object(e2e_tests.screen, "wait_for_guards") as wait,
        ):
            e2e_tests.stop_tested_copies()
        wait.assert_called_once()
        self.assertEqual(kill.call_args_list[-1].args, (101, e2e_tests.signal.SIGKILL))


class MainTests(unittest.TestCase):
    """Whatever stops the tests, the installed app comes back and the tested build leaves nothing behind."""

    def setUp(self):
        self.calls = []
        for name in ("quit_installed_app", "stop_tested_copies", "clean_up"):
            self.patch(mock.patch.object(e2e_tests, name, side_effect=self.recorder(name)))
        self.patch(mock.patch.object(e2e_tests.subprocess, "run", side_effect=self.recorder("open")))
        self.patch(mock.patch.object(e2e_tests.screen, "lock", return_value=contextlib.nullcontext()))
        self.patch(mock.patch.object(e2e_tests, "wait_for_a_free_screen"))
        # The installed app runs before the tests and is gone after them.
        self.patch(mock.patch.object(e2e_tests, "installed_copies", side_effect=[[101], []]))
        self.patch(mock.patch.object(e2e_tests.signal, "signal"))
        self.patch(mock.patch("builtins.print"))

    def patch(self, patcher):
        patcher.start()
        self.addCleanup(patcher.stop)

    def recorder(self, name: str):
        return lambda *_, **__: self.calls.append(name)

    def test_a_passing_run_cleans_up_and_reopens_the_app(self):
        with mock.patch.object(e2e_tests, "run_tests", return_value=True):
            self.assertEqual(e2e_tests.main(), 0)
        self.assertEqual(self.calls, ["quit_installed_app", "stop_tested_copies", "clean_up", "open"])

    def test_an_interrupted_run_cleans_up_and_reopens_the_app(self):
        with (
            mock.patch.object(e2e_tests, "run_tests", side_effect=KeyboardInterrupt),
            self.assertRaises(KeyboardInterrupt),
        ):
            e2e_tests.main()
        self.assertEqual(self.calls, ["quit_installed_app", "stop_tested_copies", "clean_up", "open"])

    def test_the_clean_up_runs_when_stopping_the_tested_copies_fails(self):
        def fail(*_, **__):
            self.calls.append("stop_tested_copies")
            raise e2e_tests.screen.ScreenError("ps failed")

        e2e_tests.stop_tested_copies.side_effect = fail
        with mock.patch.object(e2e_tests, "run_tests", return_value=True):
            self.assertEqual(e2e_tests.main(), 1)
        self.assertEqual(self.calls[-3:], ["stop_tested_copies", "clean_up", "open"])

    def test_the_app_comes_back_when_it_was_quit_before_the_failure(self):
        e2e_tests.quit_installed_app.side_effect = e2e_tests.screen.ScreenError("did not quit")
        for left, opened in (([], True), ([101], False)):
            self.calls.clear()
            with (
                mock.patch.object(e2e_tests, "installed_copies", side_effect=[[101], left]),
                mock.patch.object(e2e_tests, "run_tests") as run_tests,
            ):
                self.assertEqual(e2e_tests.main(), 1)
            run_tests.assert_not_called()
            self.assertEqual("open" in self.calls, opened)

    def test_a_signal_ends_the_script_through_its_clean_up(self):
        with self.assertRaises(SystemExit) as stopped:
            e2e_tests.stop(e2e_tests.signal.SIGTERM, None)
        self.assertEqual(stopped.exception.code, 128 + e2e_tests.signal.SIGTERM)


if __name__ == "__main__":
    unittest.main()
