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


if __name__ == "__main__":
    unittest.main()
