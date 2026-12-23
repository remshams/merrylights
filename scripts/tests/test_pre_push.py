import contextlib
import io
import os
import subprocess
import tempfile
import unittest
from unittest import mock

from support import RepositoryTestCase, checked_commit, load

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
        with self.assertRaises(checked_commit.CheckError):
            push.pushed_commit(lines)


class NoCommitTests(unittest.TestCase):
    def test_zeros_name_no_commit_in_both_hash_formats(self):
        self.assertTrue(push.is_none(NONE))
        self.assertTrue(push.is_none("0" * 64))
        self.assertFalse(push.is_none("0" * 39 + "1"))


class PushTests(RepositoryTestCase):
    def push(self, line: str) -> tuple[int, str]:
        """The exit code and the errors of the hook for one line of git's stdin."""
        with (
            mock.patch("sys.stdin", io.StringIO(line)),
            contextlib.redirect_stdout(io.StringIO()),
            contextlib.redirect_stderr(io.StringIO()) as errors,
        ):
            return push.main(), errors.getvalue()

    def push_commit(self, commit: str) -> tuple[int, str]:
        return self.push(f"refs/heads/main {commit} refs/heads/main {NONE}\n")

    def test_a_push_runs_the_checks_and_records_the_commit(self):
        self.assertFalse(checked_commit.record(self.main).exists())
        self.assertEqual(self.push_commit(self.main), (0, ""))
        self.assertEqual(self.ran(), ["check.sh"])
        self.assertTrue(checked_commit.record(self.main).exists())

    def test_a_failing_check_blocks_the_push_and_records_nothing(self):
        commit = self.commit({"scripts/check.sh": self.script("check.sh", "exit 1")})
        status, errors = self.push_commit(commit)
        self.assertEqual(status, 1)
        self.assertIn("check.sh failed", errors)
        self.assertFalse(checked_commit.record(commit).exists())

    def test_a_push_without_branches_checks_nothing(self):
        self.assertEqual(self.push(""), (0, ""))
        self.assertEqual(self.push(f"(delete) {NONE} refs/heads/cat {OLD}\n"), (0, ""))
        self.assertEqual(self.ran(), [])

    def test_a_git_error_blocks_the_push_with_a_message(self):
        with mock.patch.object(checked_commit, "ROOT", self.root.parent):
            status, errors = self.push_commit(self.main)
        self.assertEqual(status, 1)
        self.assertIn("not a git repository", errors)

    def test_another_commit_or_a_stray_file_blocks_the_push(self):
        self.assertEqual(self.push_commit(NEW)[0], 1)
        (self.root / "stray.txt").write_text("x")
        self.assertEqual(self.push_commit(self.main)[0], 1)
        self.assertEqual(self.ran(), [])


class HookVariableTests(unittest.TestCase):
    def test_the_repository_tests_leave_the_repository_of_a_hook_alone(self):
        clean = checked_commit.without_repository_variables(dict(os.environ))
        with tempfile.TemporaryDirectory() as folder:
            subprocess.run(["git", "init", "-q", folder], check=True, env=clean)
            tests = unittest.defaultTestLoader.loadTestsFromTestCase(PushTests)
            with mock.patch.dict(os.environ, {"GIT_DIR": f"{folder}/.git"}):
                result = unittest.TestResult()
                tests.run(result)
            self.assertTrue(result.wasSuccessful(), result.errors + result.failures)
            refs = subprocess.run(["git", "-C", folder, "for-each-ref"], capture_output=True, text=True, check=True, env=clean)
            self.assertEqual(refs.stdout, "")


if __name__ == "__main__":
    unittest.main()
