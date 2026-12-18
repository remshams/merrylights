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


if __name__ == "__main__":
    unittest.main()
