import contextlib
import io
import os
import unittest
from unittest import mock

from support import RepositoryTestCase, checked_commit


class CheckedCommitTests(RepositoryTestCase):
    def passes(self, commit: str) -> bool:
        with contextlib.redirect_stdout(io.StringIO()):
            return checked_commit.passes_check_sh(commit)

    def test_a_check_that_changes_the_checkout_proves_nothing(self):
        for change in ("echo x >stray.txt", "echo x >README.md", "git -c user.name=T -c user.email=t@t commit -q --allow-empty -m x"):
            with self.subTest(change):
                commit = self.commit({"scripts/check.sh": self.script("check.sh", change)})
                with self.assertRaisesRegex(checked_commit.CheckError, "changed during the checks"):
                    self.passes(commit)
                self.assertFalse(checked_commit.record(commit).exists())

    def test_an_untracked_file_counts_even_when_git_is_told_to_hide_it(self):
        self.git("config", "status.showUntrackedFiles", "no")
        (self.root / "stray.txt").write_text("x")
        with self.assertRaises(checked_commit.CheckError):
            self.passes(self.main)

    def test_every_worktree_sees_the_record_and_git_tracks_none_of_it(self):
        self.assertTrue(self.passes(self.main))
        self.assertEqual(self.git("status", "--porcelain"), "")
        worktree = self.root.parent / "worktree"
        self.git("worktree", "add", "-q", "--detach", str(worktree))
        with mock.patch.object(checked_commit, "ROOT", worktree):
            self.assertTrue(checked_commit.record(self.main).exists())

    def test_the_checks_get_no_variables_that_point_at_this_repository(self):
        kept = {"GIT_SSH_COMMAND": "ssh", "DIR": "x", "PATH": "/b"}
        environment = {"GIT_DIR": "/repo/.git/worktrees/cat", "GIT_INDEX_FILE": "i", **kept}
        self.assertEqual(checked_commit.without_repository_variables(environment), kept)

    def test_a_hook_runs_the_checks_without_them(self):
        commit = self.commit({"scripts/check.sh": self.script("check.sh", 'test -z "${GIT_DIR:-}"')})
        with mock.patch.dict(os.environ, {"GIT_DIR": str(self.root / ".git")}):
            self.assertTrue(self.passes(commit))


if __name__ == "__main__":
    unittest.main()
