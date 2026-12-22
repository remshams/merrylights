import contextlib
import io
import os
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from support import load

push = load("pre-push.py")
NONE = "0" * 40
OLD = "a" * 40
NEW = "b" * 40


class PushedCommitTests(unittest.TestCase):
    def test_a_new_branch_needs_tests(self):
        self.assertEqual(push.pushed_commit([f"refs/heads/cat {NEW} refs/heads/cat {NONE}\n"]), NEW)

    def test_a_deleted_branch_and_a_tag_need_none(self):
        lines = [f"(delete) {NONE} refs/heads/cat {OLD}", f"refs/tags/v1 {NEW} refs/tags/v1 {NONE}"]
        self.assertIsNone(push.pushed_commit(lines))

    def test_two_branches_at_once_are_refused(self):
        lines = [f"refs/heads/cat {NEW} refs/heads/cat {OLD}", f"refs/heads/dog {NEW} refs/heads/dog {OLD}"]
        with self.assertRaises(push.PushError):
            push.pushed_commit(lines)


class GitVariableTests(unittest.TestCase):
    def setUp(self):
        # Whatever runs these tests may point git at its repository. These tests set the variables themselves.
        environment = mock.patch.dict(os.environ, push.without_repository_variables(dict(os.environ)), clear=True)
        environment.start()
        self.addCleanup(environment.stop)

    def test_the_checks_get_no_variables_that_point_at_this_repository(self):
        kept = {"GIT_SSH_COMMAND": "ssh", "DIR": "x", "PATH": "/b"}
        environment = {"GIT_DIR": "/repo/.git/worktrees/cat", "GIT_INDEX_FILE": "i", **kept}
        self.assertEqual(push.without_repository_variables(environment), kept)

    def test_the_hook_runs_the_checks_without_them(self):
        real_run = subprocess.run
        checks = []

        def run(command, **options):
            if command[0] == "git":
                return real_run(command, **options)
            checks.append(options["env"])
            return subprocess.CompletedProcess(command, 0)

        with (
            mock.patch.dict(os.environ, {"GIT_DIR": "/repo/.git/worktrees/cat"}),
            mock.patch.object(push.subprocess, "run", run),
            contextlib.redirect_stdout(io.StringIO()),
        ):
            push.run("scripts/check.sh")
        self.assertNotIn("GIT_DIR", checks[0])

    def test_the_repository_tests_leave_the_repository_of_a_hook_alone(self):
        with tempfile.TemporaryDirectory() as folder:
            subprocess.run(["git", "init", "-q", folder], check=True)
            tests = unittest.defaultTestLoader.loadTestsFromTestCase(RepositoryTests)
            with mock.patch.dict(os.environ, {"GIT_DIR": f"{folder}/.git"}):
                result = unittest.TestResult()
                tests.run(result)
            self.assertTrue(result.wasSuccessful(), result.errors + result.failures)
            refs = subprocess.run(["git", "-C", folder, "for-each-ref"], capture_output=True, text=True, check=True)
            self.assertEqual(refs.stdout, "")


class NoCommitTests(unittest.TestCase):
    def test_zeros_name_no_commit_in_both_hash_formats(self):
        self.assertTrue(push.is_none(NONE))
        self.assertTrue(push.is_none("0" * 64))
        self.assertFalse(push.is_none("0" * 39 + "1"))


class RepositoryTests(unittest.TestCase):
    """Runs the git questions against a small repository of its own."""

    def setUp(self):
        # A hook in a worktree gets GIT_DIR, and git would then ignore the folder of this repository. The user's own git
        # settings, such as core.quotepath, would change what these tests see.
        clean = {**push.without_repository_variables(dict(os.environ)), "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1"}
        environment = mock.patch.dict(os.environ, clean, clear=True)
        environment.start()
        self.addCleanup(environment.stop)
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.addCleanup(setattr, push, "ROOT", push.ROOT)
        push.ROOT = self.root
        self.git("init", "-q", "-b", "main")
        self.main = self.commit()

    def git(self, *arguments: str) -> str:
        command = ["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", *arguments]
        return subprocess.run(command, cwd=self.root, capture_output=True, text=True, check=True).stdout.strip()

    def commit(self) -> str:
        self.git("commit", "-q", "--allow-empty", "-m", "change")
        return self.git("rev-parse", "HEAD")

    def push(self, line: str, failing: bool = False) -> tuple[int, list[tuple[str, ...]]]:
        """Runs the hook for one line of git's stdin."""
        commands = []

        def run(*command: str) -> None:
            commands.append(command)
            if failing:
                raise push.PushError("failed.")

        with (
            mock.patch.object(push, "run", run),
            mock.patch("sys.stdin", io.StringIO(line)),
            contextlib.redirect_stdout(io.StringIO()),
            contextlib.redirect_stderr(io.StringIO()),
        ):
            return push.main(), commands

    def test_a_push_runs_the_checks_and_nothing_else(self):
        head = self.commit()
        self.assertEqual(self.push(f"refs/heads/main {head} refs/heads/main {self.main}\n"), (0, [("scripts/check.sh",)]))

    def test_a_failing_check_blocks_the_push(self):
        self.assertEqual(self.push(f"refs/heads/main {self.main} refs/heads/main {NONE}\n", failing=True)[0], 1)

    def test_a_push_without_branches_checks_nothing(self):
        self.assertEqual(self.push(""), (0, []))
        self.assertEqual(self.push(f"(delete) {NONE} refs/heads/cat {OLD}\n"), (0, []))

    def test_a_git_error_blocks_the_push_with_a_message(self):
        with mock.patch.object(push, "check_checkout", side_effect=subprocess.CalledProcessError(1, ["git", "x"], "", "bad")):
            self.assertEqual(self.push(f"refs/heads/main {self.main} refs/heads/main {NONE}\n")[0], 1)

    def test_the_checkout_must_be_the_pushed_commit_without_changes(self):
        push.check_checkout(self.main)
        with self.assertRaises(push.PushError):
            push.check_checkout(NEW)
        (self.root / "stray.txt").write_text("x")
        with self.assertRaises(push.PushError):
            push.check_checkout(self.main)


if __name__ == "__main__":
    unittest.main()
