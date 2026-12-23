import contextlib
import io
import subprocess
import unittest
from unittest import mock

from support import RepositoryTestCase, checked_commit, load

mac = load("mac-checks.py")
README = "![A cat](docs/screenshots/cat.png)\n"


class MacChecksTests(RepositoryTestCase):
    def setUp(self):
        super().setUp()
        docs_check = f"open({str(self.log)!r}, 'a').write('doc-references.py\\n')\n"
        self.main = self.commit({"scripts/doc-references.py": docs_check, "docs/screenshots/dog.png": "dog"})
        self.git("update-ref", "refs/remotes/origin/main", self.main)

    def report(self, platform: str = "darwin", error: str = "") -> tuple[int, list[dict[str, str]], str]:
        """The exit code, the posted statuses and the errors. A fake gh stands in for GitHub."""
        real_run = subprocess.run
        posted = []

        def run(command, **options):
            if command[0] != "gh":
                return real_run(command, **options)
            if error:
                return subprocess.CompletedProcess(command, 1, "", error)
            if "-f" in command:
                fields = dict(field.split("=", 1) for field in command if "=" in field)
                posted.append({"path": command[3], **fields})
            return subprocess.CompletedProcess(command, 0, "", "")

        with (
            mock.patch.object(subprocess, "run", run),
            mock.patch.object(mac.sys, "platform", platform),
            contextlib.redirect_stdout(io.StringIO()),
            contextlib.redirect_stderr(io.StringIO()) as errors,
        ):
            return mac.main(), posted, errors.getvalue()

    def assert_posts(self, state: str, commit: str, **options: str) -> None:
        status, posted, errors = self.report(**options)
        self.assertEqual(errors, "")
        self.assertEqual(status, 0 if state == "success" else 1)
        self.assertEqual([post["state"] for post in posted], [state])
        self.assertEqual(posted[0]["path"], "repos/{owner}/{repo}/statuses/" + commit)
        self.assertEqual(posted[0]["context"], "Mac checks")

    def test_runs_the_checks_once_and_then_only_reports(self):
        commit = self.commit({"Cat.swift": "x"})
        self.assert_posts("success", commit)
        self.assertEqual(self.ran(), ["check.sh"])
        self.assert_posts("success", commit)
        self.assert_posts("success", commit, platform="linux")
        self.assertEqual(self.ran(), ["check.sh"])

    def test_a_new_commit_runs_the_checks_again(self):
        self.report()
        self.assert_posts("success", self.commit({"Cat.swift": "x"}))
        self.assertEqual(self.ran(), ["check.sh", "check.sh"])

    def test_reports_a_failure_and_records_no_pass(self):
        commit = self.commit({"scripts/check.sh": self.script("check.sh", "exit 1")})
        self.assert_posts("failure", commit)
        self.assert_posts("failure", commit)
        self.assertEqual(self.ran(), ["check.sh", "check.sh"])

    def test_posts_nothing_for_a_checkout_that_isnt_the_commit(self):
        commit = self.commit({"scripts/check.sh": self.script("check.sh", "echo x >stray.txt")})
        status, posted, errors = self.report()
        self.assertEqual((status, posted), (1, []))
        self.assertIn("changed during the checks", errors)
        status, posted, _ = self.report()
        self.assertEqual((status, posted), (1, []))
        self.assertEqual(self.ran(), ["check.sh"])
        self.assertFalse(checked_commit.record(commit).exists())

    def test_a_commit_that_github_doesnt_have_runs_nothing(self):
        status, posted, errors = self.report(error="gh: Not Found (HTTP 404)")
        self.assertEqual((status, posted, self.ran()), (1, [], []))
        self.assertIn("isn't on GitHub yet", errors)

    def test_another_error_of_github_keeps_its_message(self):
        self.assertIn("HTTP 401", self.report(error="gh: Bad credentials (HTTP 401)")[2])
        self.assertEqual(self.ran(), [])

    def test_the_readme_and_its_images_need_only_the_names_check_on_any_machine(self):
        commit = self.commit({"README.md": README, "docs/screenshots/cat.png": "cat"})
        self.assert_posts("success", commit, platform="linux")
        self.assertEqual(self.ran(), ["doc-references.py"])
        self.assertFalse(checked_commit.record(commit).exists())

    def test_a_readme_that_names_something_gone_fails(self):
        self.git("update-ref", "refs/remotes/origin/main", self.commit({"scripts/doc-references.py": "raise SystemExit(1)"}))
        self.assert_posts("failure", self.commit({"README.md": README}), platform="linux")

    def test_a_readme_that_only_passes_with_uncommitted_changes_gets_no_status(self):
        self.commit({"README.md": README})
        (self.root / "README.md").write_text("Hi\n")
        status, posted, errors = self.report(platform="linux")
        self.assertEqual((status, posted, self.ran()), (1, [], []))
        self.assertIn("The checkout has changes", errors)

    def test_the_comparison_starts_where_the_branch_left_main(self):
        self.git("checkout", "-q", "-b", "docs")
        commit = self.commit({"README.md": README})
        self.git("checkout", "-q", "main")
        self.git("update-ref", "refs/remotes/origin/main", self.commit({"Cat.swift": "x"}))
        self.git("checkout", "-q", "docs")
        self.assert_posts("success", commit, platform="linux")

    def test_everything_else_needs_a_mac(self):
        for name, files in {
            "code": {"README.md": README, "Cat.swift": "x"},
            "another document": {"README.md": README, "docs/guide.md": "x"},
            "an image the README doesn't show": {"README.md": README, "docs/screenshots/dog.png": "new dog"},
            "code that the README shows as an image": {"README.md": "![](docs/screenshots/Cat.swift)", "docs/screenshots/Cat.swift": "x"},
            "an image of the app": {"README.md": "![](Sources/cat.png)", "Sources/cat.png": "cat"},
            "a name with a line break": {"README.md\nCat.swift": "x"},
            "a name with a space in front": {" README.md": "x"},
        }.items():
            with self.subTest(name):
                self.git("reset", "-q", "--hard", self.main)
                self.commit(files)
                status, posted, errors = self.report(platform="linux")
                self.assertEqual((status, posted, self.ran()), (1, [], []))
                self.assertIn("needs check.sh on macOS", errors)

    def test_a_branch_without_changes_or_without_a_readme_needs_a_mac(self):
        self.assertIn("needs check.sh on macOS", self.report(platform="linux")[2])
        self.git("rm", "-q", "README.md")
        self.commit({})
        self.assertIn("needs check.sh on macOS", self.report(platform="linux")[2])

    def test_code_moved_out_of_the_way_counts_as_a_change(self):
        self.git("update-ref", "refs/remotes/origin/main", self.commit({"README.md": README, "Cat.png": "cat\n" * 50}))
        (self.root / "Cat.png").rename(self.root / "docs/screenshots/cat.png")
        self.commit({})
        self.assertIn("needs check.sh on macOS", self.report(platform="linux")[2])


if __name__ == "__main__":
    unittest.main()
