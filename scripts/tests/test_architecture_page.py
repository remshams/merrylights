import contextlib
import io
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from support import load

page = load("architecture-page.py")


class ArchitecturePageTests(unittest.TestCase):
    def run_check(self, check: str | None, **environment: str) -> tuple[int, str]:
        with tempfile.TemporaryDirectory() as folder:
            skill = Path(folder)
            if check is not None:
                (skill / "scripts").mkdir()
                (skill / "scripts/check.ts").write_text(check)
            errors = io.StringIO()
            with (
                mock.patch.dict(os.environ, environment),
                contextlib.redirect_stderr(errors),
                contextlib.redirect_stdout(io.StringIO()),
            ):
                code = page.main(skill, skill)
            return code, errors.getvalue()

    def test_follows_the_verdict_of_the_skill(self):
        self.assertEqual(self.run_check("process.exit(0)"), (0, ""))
        code, errors = self.run_check("process.exit(1)")
        self.assertEqual(code, 1)
        self.assertIn("scripts/build.ts docs/architecture", errors)

    def test_only_github_may_lack_the_skill(self):
        self.assertEqual(self.run_check(None, GITHUB_ACTIONS="true"), (0, ""))
        code, errors = self.run_check(None, GITHUB_ACTIONS="")
        self.assertEqual(code, 1)
        self.assertIn("skill is missing", errors)


if __name__ == "__main__":
    unittest.main()
