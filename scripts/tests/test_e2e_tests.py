import re
import unittest

from support import SCRIPTS, load

e2e_tests = load("e2e-tests.py")
ROOT = SCRIPTS.parent


class IsolationTests(unittest.TestCase):
    """The clean-up finds what `Merrylights --isolated <name>` leaves behind only while the names agree."""

    def test_the_settings_domain_matches_the_app(self):
        bundle_identifier = e2e_tests.ISOLATED_DOMAINS.removesuffix(".isolated.")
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


if __name__ == "__main__":
    unittest.main()
