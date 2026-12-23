import contextlib
import io
import tempfile
import unittest
from pathlib import Path

from support import load

checker = load("doc-references.py")

CODE = "enum FrameRate {\n    static let smooth = 20\n    enum Kind {}\n}\n"


class DocReferenceTests(unittest.TestCase):
    def run_check(self, architecture: str) -> tuple[int, str]:
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for path, text in {
                "Sources/Merrylights/Shared/FrameRate.swift": CODE,
                "scripts/check.sh": "",
                "docs/architecture/architecture.md": architecture,
            }.items():
                (root / path).parent.mkdir(parents=True, exist_ok=True)
                (root / path).write_text(text)
            errors = io.StringIO()
            with contextlib.redirect_stderr(errors), contextlib.redirect_stdout(io.StringIO()):
                code = checker.main(root)
            return code, errors.getvalue()

    def test_accepts_names_and_paths_that_exist(self):
        doc = (
            "The overlay draws at `FrameRate.smooth` in `Shared`, see `Shared/FrameRate.swift`, `check.sh`\n"
            "and [the script](../../scripts/check.sh).\n"
        )
        self.assertEqual(self.run_check(doc), (0, ""))

    def test_rejects_a_member_that_is_gone(self):
        code, errors = self.run_check("The overlay draws at `FrameRate.calm`.\n")
        self.assertEqual(code, 1)
        self.assertIn("architecture.md:1 names `FrameRate.calm`", errors)

    def test_checks_a_nested_type_like_a_member(self):
        self.assertEqual(self.run_check("Each rate has a `FrameRate.Kind`.\n"), (0, ""))
        code, errors = self.run_check("Each rate has a `FrameRate.Speed`.\n")
        self.assertEqual(code, 1)
        self.assertIn("`FrameRate.Speed`", errors)

    def test_rejects_a_link_to_a_file_that_is_gone(self):
        code, errors = self.run_check("Run [the watcher](../../scripts/watch-lock.swift).\n")
        self.assertEqual(code, 1)
        self.assertIn("links to ../../scripts/watch-lock.swift", errors)

    def test_rejects_a_path_that_is_gone(self):
        code, errors = self.run_check("It lives in `Infrastructure/Audio/SpeakerPlayer.swift`.\n")
        self.assertEqual(code, 1)
        self.assertIn("names Infrastructure/Audio/SpeakerPlayer.swift", errors)

    def test_rejects_a_participant_that_is_gone(self):
        code, errors = self.run_check("```mermaid\nsequenceDiagram\n    participant Watch as ScreenWatch\n```\n")
        self.assertEqual(code, 1)
        self.assertIn("architecture.md:3 shows ScreenWatch", errors)

    def test_rejects_a_count_of_what_the_code_lists(self):
        for count in ("24 kinds of charms", "Eight flashing patterns", "one of six ready-made garlands", "Six garlands come\nready-made",
            "29 different kinds of charm", "a dozen carols", "**29** charms", "sixteen kinds of very festive charms"):
            with self.subTest(count):
                code, errors = self.run_check(f"The user has {count}.\n")
                self.assertEqual(code, 1)
                self.assertIn("architecture.md:1 says", errors)

    def test_rejects_a_count_in_a_diagram(self):
        code, errors = self.run_check('```mermaid\nflowchart TD\n    infra["Infrastructure<br>4 folders"]\n```\n')
        self.assertEqual(code, 1)
        self.assertIn('architecture.md:3 says "4 folders"', errors)

    def test_accepts_numbers_that_are_rules(self):
        doc = (
            "You have two garlands, one for each occasion. No pattern has more than two flashes a second. It has 24\n"
            "doors. On 27 December the surprises rest. A feature can have two folders. After 15 seconds the surprises\n"
            "stop. There are plenty of patterns. The first one is from 1995:\n\n"
            "- Carols\n"
        )
        self.assertEqual(self.run_check(doc), (0, ""))

    def test_ignores_other_code_in_a_fence(self):
        self.assertEqual(self.run_check("```swift\nlet text = `ScreenWatch`\n```\n"), (0, ""))


if __name__ == "__main__":
    unittest.main()
