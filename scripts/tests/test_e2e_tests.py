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
    """The clean-up finds what `Merrylights --isolated <name>` leaves behind only while the names agree."""

    def test_the_settings_domain_matches_the_app(self):
        bundle_identifier = e2e_tests.APP_DOMAIN
        project = (ROOT / "Merrylights.xcodeproj/project.pbxproj").read_text()
        self.assertIn(f"PRODUCT_BUNDLE_IDENTIFIER = {bundle_identifier};", project)
        self.assertIn('"\\(domain).isolated.\\($0)"', self.isolation())

    def test_the_folder_matches_the_app(self):
        self.assertIn(f'"{e2e_tests.ISOLATED_FOLDER.name}/\\($0)"', self.isolation())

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
    def test_deletes_the_isolated_settings_and_files_and_keeps_the_app_s(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        preferences = Path(folder.name) / "Preferences"
        preferences.mkdir()
        isolated = preferences / f"{e2e_tests.ISOLATED_DOMAINS}cat.plist"
        app = preferences / f"{e2e_tests.APP_DOMAIN}.plist"
        isolated.touch()
        app.touch()
        files = Path(folder.name) / "Merrylights Isolated"
        (files / "cat").mkdir(parents=True)
        with (
            mock.patch.object(e2e_tests, "PREFERENCES", preferences),
            mock.patch.object(e2e_tests, "ISOLATED_FOLDER", files),
            mock.patch.object(e2e_tests.subprocess, "run") as run,
        ):
            e2e_tests.clean_up()
        self.assertFalse(isolated.exists())
        self.assertTrue(app.exists())
        self.assertFalse(files.exists())
        self.assertEqual(run.call_args.args[0], ["defaults", "delete", f"{e2e_tests.ISOLATED_DOMAINS}cat"])


class RunTestsTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.log = Path(folder.name) / "e2e-tests.log"

    def run_with(self, output: str, code: int = 0) -> bool:
        def xcodebuild(command, stdout, **_):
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

    def test_fails_when_no_test_ran(self):
        self.assertFalse(self.run_with("\t Executed 0 tests, with 0 failures (0 unexpected) in 0.0 seconds\n"))
        self.assertFalse(self.run_with("** TEST SUCCEEDED **\n"))

    def test_fails_when_xcodebuild_fails(self):
        self.assertFalse(self.run_with("\t Executed 9 tests, with 1 failure (0 unexpected) in 117.9 seconds\n", 65))


class SettingsTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.saved = Path(folder.name) / "settings.plist"
        patcher = mock.patch.object(e2e_tests, "SAVED_SETTINGS", self.saved)
        patcher.start()
        self.addCleanup(patcher.stop)

    def defaults(self, failing: str):
        def run(command, **_):
            if command[1] == "export" and failing != "export":
                self.saved.touch()
            return subprocess.CompletedProcess(command, 1 if command[1] == failing else 0)

        return mock.patch.object(e2e_tests.subprocess, "run", side_effect=run)

    def test_a_failed_copy_stops_the_run(self):
        with self.defaults(failing="export"), self.assertRaises(e2e_tests.screen.ScreenError):
            e2e_tests.save_settings()
        self.assertFalse(self.saved.exists())

    def test_a_copy_left_by_a_failed_restore_stops_the_next_run(self):
        self.saved.write_text("the user's settings")
        with self.assertRaisesRegex(e2e_tests.screen.ScreenError, "earlier run"):
            e2e_tests.check_no_settings_are_left()

    def test_a_restored_copy_is_deleted_so_the_next_run_can_go_on(self):
        with self.defaults(failing=""):
            e2e_tests.save_settings()
            e2e_tests.restore_settings()
        e2e_tests.check_no_settings_are_left()

    def test_a_failed_restore_says_how_to_put_the_settings_back(self):
        self.saved.touch()
        with (
            self.defaults(failing="import"),
            self.assertRaisesRegex(e2e_tests.screen.ScreenError, str(e2e_tests.SAVED_SETTINGS)),
        ):
            e2e_tests.restore_settings()

    def test_the_restore_deletes_before_it_imports(self):
        self.saved.touch()
        with self.defaults(failing="") as run:
            e2e_tests.restore_settings()
        self.assertEqual([call.args[0][1] for call in run.call_args_list], ["delete", "import"])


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
        ):
            e2e_tests.stop_tested_copies()
        self.assertEqual(kill.call_args_list[-1].args, (101, e2e_tests.signal.SIGKILL))


class MainTests(unittest.TestCase):
    """Whatever stops the tests, the installed app comes back with its settings."""

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.saved = Path(folder.name) / "settings.plist"
        self.calls = []
        for name in ("quit_installed_app", "stop_tested_copies", "clean_up"):
            self.patch(mock.patch.object(e2e_tests, name, side_effect=self.recorder(name)))
        self.patch(mock.patch.object(e2e_tests, "save_settings", side_effect=self.save))
        self.patch(mock.patch.object(e2e_tests, "restore_settings", side_effect=self.restore))
        self.patch(mock.patch.object(e2e_tests, "SAVED_SETTINGS", self.saved))
        self.patch(mock.patch.object(e2e_tests.subprocess, "run", side_effect=self.recorder("open")))
        self.patch(mock.patch.object(e2e_tests.screen, "lock", return_value=contextlib.nullcontext()))
        self.patch(mock.patch.object(e2e_tests, "wait_for_a_free_screen"))
        # The installed app runs before the tests and is gone after them.
        self.patch(mock.patch.object(e2e_tests, "installed_copies", side_effect=[[101], []]))
        self.patch(mock.patch.object(e2e_tests.signal, "signal"))
        self.patch(mock.patch.object(e2e_tests.signal, "pthread_sigmask", side_effect=self.mask))
        self.patch(mock.patch("builtins.print"))

    def patch(self, patcher):
        patcher.start()
        self.addCleanup(patcher.stop)

    def recorder(self, name: str):
        return lambda *_, **__: self.calls.append(name)

    def save(self):
        self.calls.append("save_settings")
        self.saved.touch()

    def restore(self):
        self.calls.append("restore_settings")
        self.saved.unlink()

    def mask(self, how, signals):
        self.assertEqual(signals, {e2e_tests.signal.SIGINT, e2e_tests.signal.SIGTERM, e2e_tests.signal.SIGHUP})
        self.calls.append("block" if how == e2e_tests.signal.SIG_BLOCK else "unblock")

    def test_a_passing_run_puts_everything_back(self):
        with mock.patch.object(e2e_tests, "run_tests", return_value=True):
            self.assertEqual(e2e_tests.main(), 0)
        self.assertEqual(self.calls, [
            "quit_installed_app", "save_settings", "block", "stop_tested_copies", "restore_settings", "clean_up",
            "unblock", "open"])

    def test_an_interrupted_run_puts_everything_back(self):
        with (
            mock.patch.object(e2e_tests, "run_tests", side_effect=KeyboardInterrupt),
            self.assertRaises(KeyboardInterrupt),
        ):
            e2e_tests.main()
        self.assertEqual(self.calls[-6:], [
            "block", "stop_tested_copies", "restore_settings", "clean_up", "unblock", "open"])

    def test_without_saved_settings_the_tests_dont_run_and_nothing_is_restored(self):
        e2e_tests.save_settings.side_effect = e2e_tests.screen.ScreenError("no settings")
        with mock.patch.object(e2e_tests, "run_tests") as run_tests:
            self.assertEqual(e2e_tests.main(), 1)
        run_tests.assert_not_called()
        self.assertEqual(self.calls, ["quit_installed_app", "open"])

    def test_every_step_runs_when_one_before_it_fails(self):
        def fail(name):
            def step(*_, **__):
                self.calls.append(name)
                raise e2e_tests.screen.ScreenError(name)

            return step

        e2e_tests.stop_tested_copies.side_effect = fail("stop_tested_copies")
        with mock.patch.object(e2e_tests, "run_tests", return_value=True):
            self.assertEqual(e2e_tests.main(), 1)
        self.assertEqual(self.calls[-5:], ["stop_tested_copies", "restore_settings", "clean_up", "unblock", "open"])

    def test_settings_that_couldnt_be_put_back_keep_the_app_closed(self):
        def fail():
            self.calls.append("restore_settings")
            raise e2e_tests.screen.ScreenError("no import")

        e2e_tests.restore_settings.side_effect = fail
        with mock.patch.object(e2e_tests, "run_tests", return_value=True):
            self.assertEqual(e2e_tests.main(), 1)
        self.assertIn("clean_up", self.calls)
        self.assertNotIn("open", self.calls)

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

    def test_a_copy_left_by_a_failed_restore_leaves_the_running_app_alone(self):
        self.saved.write_text("the user's settings")
        with mock.patch.object(e2e_tests, "run_tests") as run_tests:
            self.assertEqual(e2e_tests.main(), 1)
        run_tests.assert_not_called()
        self.assertEqual(self.calls, [])
        self.assertEqual(self.saved.read_text(), "the user's settings")

    def test_a_signal_ends_the_script_through_its_clean_up(self):
        with self.assertRaises(SystemExit) as stopped:
            e2e_tests.stop(e2e_tests.signal.SIGTERM, None)
        self.assertEqual(stopped.exception.code, 128 + e2e_tests.signal.SIGTERM)

if __name__ == "__main__":
    unittest.main()
