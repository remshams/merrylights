import contextlib
import importlib.util
import io
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "unused-code.py"
# The script imports swift_code.py from its own folder.
sys.path.insert(0, str(SCRIPT.parent))
spec = importlib.util.spec_from_file_location("unused_code", SCRIPT)
checker = importlib.util.module_from_spec(spec)
spec.loader.exec_module(checker)


class UnusedCodeTests(unittest.TestCase):
    def run_check(self, app: str, core: str = "", test: str = "") -> tuple[int, str]:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for path, text in {
                "Sources/Merrylights/App.swift": app,
                "MerryCore/Sources/MerryCore/Core.swift": core,
                "MerryCore/Tests/MerryCoreTests/CoreTests.swift": test,
            }.items():
                (root / path).parent.mkdir(parents=True, exist_ok=True)
                (root / path).write_text(text)
            errors = io.StringIO()
            with contextlib.redirect_stderr(errors), contextlib.redirect_stdout(io.StringIO()):
                code = checker.main(root)
            return code, errors.getvalue()

    def test_accepts_a_member_the_app_uses(self):
        core = "public struct Lights {\n    public var isBrisk: Bool { true }\n}"
        self.assertEqual(self.run_check("print(Lights().isBrisk)", core), (0, ""))

    def test_rejects_a_member_nobody_uses_any_more(self):
        core = "public struct Lights {\n    public var isBrisk: Bool { true }\n}"
        code, errors = self.run_check("print(Lights())", core)
        self.assertEqual(code, 1)
        self.assertIn("MerryCore/Sources/MerryCore/Core.swift:2 isBrisk", errors)

    def test_a_use_in_a_test_keeps_nothing_alive(self):
        core = "public struct Lights {\n    public var isBrisk: Bool { true }\n}"
        code, errors = self.run_check("print(Lights())", core, "print(Lights().isBrisk)")
        self.assertEqual(code, 1)
        self.assertIn("isBrisk", errors)

    def test_a_name_in_a_comment_or_a_string_keeps_nothing_alive(self):
        app = 'func rest() {}\n// rest() is gone\nlet text = "rest"\nlet used = text'
        code, errors = self.run_check(app)
        self.assertEqual(code, 1)
        self.assertIn("App.swift:1 rest", errors)

    def test_accepts_a_name_inside_an_interpolation(self):
        self.assertEqual(self.run_check('let count = 3\nlet text = "\\(count) lights"\nprint(text)'), (0, ""))

    def test_accepts_overrides_and_what_macOS_calls(self):
        app = (
            "final class Panel: NSPanel { override var canBecomeKey: Bool { true } }\n"
            "final class Delegate { func applicationDidFinishLaunching(_ note: Notification) {} }\n"
            "let panel = Panel()\nlet delegate = Delegate()\nprint(panel, delegate)"
        )
        self.assertEqual(self.run_check(app), (0, ""))


if __name__ == "__main__":
    unittest.main()
