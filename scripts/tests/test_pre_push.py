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


class PushedBranchTests(unittest.TestCase):
    def test_a_new_branch_needs_tests(self):
        self.assertEqual(push.pushed_branch([f"refs/heads/cat {NEW} refs/heads/cat {NONE}\n"]), (NEW, NONE))

    def test_a_deleted_branch_and_a_tag_need_none(self):
        lines = [f"(delete) {NONE} refs/heads/cat {OLD}", f"refs/tags/v1 {NEW} refs/tags/v1 {NONE}"]
        self.assertIsNone(push.pushed_branch(lines))

    def test_two_branches_at_once_are_refused(self):
        lines = [f"refs/heads/cat {NEW} refs/heads/cat {OLD}", f"refs/heads/dog {NEW} refs/heads/dog {OLD}"]
        with self.assertRaises(push.PushError):
            push.pushed_branch(lines)


class CoreSourcesTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.addCleanup(setattr, push, "ROOT", push.ROOT)
        push.ROOT = Path(folder.name)
        for name in ["Twinkle/Twinkle.swift", "Twinkle/TwinkleStore.swift", "Carols/Score.swift"]:
            path = push.ROOT / "MerryCore/Sources/MerryCore/Features" / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("")

    def test_keeps_the_swift_sources_of_the_package(self):
        paths = ["Sources/MerryCore/Features/Twinkle/Twinkle.swift", "Package.swift", "Sources/MerryCore/README.md"]
        self.assertEqual(push.core_sources_to_mutate(paths), ["Sources/MerryCore/Features/Twinkle/Twinkle.swift"])

    def test_a_deleted_source_has_nothing_to_mutate(self):
        self.assertEqual(push.core_sources_to_mutate(["Sources/MerryCore/Features/Twinkle/Gone.swift"]), [])

    def test_a_changed_test_mutates_the_sources_of_its_folder(self):
        paths = ["Tests/MerryCoreTests/Features/Twinkle/TwinkleTests.swift"]
        self.assertEqual(
            push.core_sources_to_mutate(paths),
            ["Sources/MerryCore/Features/Twinkle/Twinkle.swift", "Sources/MerryCore/Features/Twinkle/TwinkleStore.swift"],
        )

    def test_a_test_outside_a_source_folder_mutates_everything(self):
        self.assertIsNone(push.core_sources_to_mutate(["Tests/MerryCoreTests/Support.swift"]))
        self.assertIsNone(push.core_sources_to_mutate(["Tests/MerryCoreTests/Features/Sleigh/SleighTests.swift"]))

    def test_an_unknown_start_mutates_everything(self):
        self.assertIsNone(push.changed_core_sources(NEW, None))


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
        self.main = self.commit("Sources/MerryCore/Snow.swift")
        self.git("update-ref", "refs/remotes/origin/main", self.main)

    def git(self, *arguments: str) -> str:
        command = ["git", "-c", "user.name=Test", "-c", "user.email=test@example.com", *arguments]
        return subprocess.run(command, cwd=self.root, capture_output=True, text=True, check=True).stdout.strip()

    def commit(self, *paths: str) -> str:
        for path in paths:
            file = self.root / "MerryCore" / path
            file.parent.mkdir(parents=True, exist_ok=True)
            file.write_text(file.read_text() + "x" if file.exists() else "x")
        self.git("add", ".")
        self.git("commit", "-q", "-m", "change")
        return self.git("rev-parse", "HEAD")

    def test_a_new_branch_starts_where_it_left_main(self):
        self.git("switch", "-q", "-c", "cat")
        head = self.commit("Sources/MerryCore/Cat.swift", "Package.swift")
        start = push.base(head, NONE, "origin")
        self.assertEqual(start, self.main)
        self.assertEqual(push.changed_core_sources(head, start), ["Sources/MerryCore/Cat.swift"])

    def test_a_moved_branch_starts_at_the_remote_commit(self):
        old = self.commit("Sources/MerryCore/Cat.swift")
        head = self.commit("Sources/MerryCore/Dog.swift")
        self.assertEqual(push.changed_core_sources(head, push.base(head, old, "origin")), ["Sources/MerryCore/Dog.swift"])

    def test_a_rebased_branch_starts_where_it_left_main(self):
        self.git("switch", "-q", "-c", "cat")
        old = self.commit("Sources/MerryCore/Cat.swift")
        self.git("switch", "-q", "main")
        self.git("update-ref", "refs/remotes/origin/main", self.commit("Sources/MerryCore/Dog.swift"))
        self.git("switch", "-q", "cat")
        self.git("rebase", "-q", "main")
        head = self.git("rev-parse", "HEAD")
        self.assertEqual(push.changed_core_sources(head, push.base(head, old, "origin")), ["Sources/MerryCore/Cat.swift"])

    def push(self, line: str, failing: str | None = None) -> tuple[int, list[tuple[str, ...]]]:
        """Runs the hook for one line of git's stdin. Commands that contain `failing` fail."""
        commands = []

        def run(*command: str) -> None:
            commands.append(command)
            if failing and failing in " ".join(command):
                raise push.PushError("failed.")

        with (
            mock.patch.object(push, "run", run),
            mock.patch("sys.stdin", io.StringIO(line)),
            mock.patch("sys.argv", ["pre-push.py", "origin"]),
            contextlib.redirect_stdout(io.StringIO()),
            contextlib.redirect_stderr(io.StringIO()),
        ):
            return push.main(), commands

    def test_a_push_runs_the_checks_mutates_the_changed_sources_and_runs_the_end_to_end_tests(self):
        head = self.commit("Sources/MerryCore/Cat.swift")
        status, commands = self.push(f"refs/heads/main {head} refs/heads/main {self.main}\n")
        self.assertEqual(status, 0)
        self.assertEqual(commands[0], ("scripts/check.sh",))
        self.assertEqual(commands[1][1:], ("scripts/mutation-tests.py", "Sources/MerryCore/Cat.swift"))
        self.assertEqual(commands[2][1:], ("scripts/e2e-tests.py",))

    def test_a_push_without_changed_sources_or_tests_mutates_nothing(self):
        head = self.commit("Package.swift")
        status, commands = self.push(f"refs/heads/main {head} refs/heads/main {self.main}\n")
        self.assertEqual(status, 0)
        self.assertEqual([command[-1] for command in commands], ["scripts/check.sh", "scripts/e2e-tests.py"])

    def test_an_unknown_start_mutates_the_whole_package(self):
        self.git("update-ref", "-d", "refs/remotes/origin/main")
        status, commands = self.push(f"refs/heads/main {self.main} refs/heads/main {OLD}\n")
        self.assertEqual(status, 0)
        self.assertEqual(commands[1][1:], ("scripts/mutation-tests.py",))

    def test_an_old_commit_this_clone_lacks_starts_where_the_branch_left_main(self):
        head = self.commit("Sources/MerryCore/Cat.swift")
        self.assertEqual(push.base(head, OLD, "origin"), self.main)

    def test_a_failing_check_blocks_the_push(self):
        head = self.commit("Sources/MerryCore/Cat.swift")
        line = f"refs/heads/main {head} refs/heads/main {self.main}\n"
        self.assertEqual(self.push(line, failing="check.sh")[0], 1)
        self.assertEqual(self.push(line, failing="mutation-tests.py")[0], 1)
        self.assertEqual(self.push(line, failing="e2e-tests.py")[0], 1)

    def test_a_push_without_branches_checks_nothing(self):
        self.assertEqual(self.push(""), (0, []))
        self.assertEqual(self.push(f"(delete) {NONE} refs/heads/cat {OLD}\n"), (0, []))

    def test_a_git_error_blocks_the_push_with_a_message(self):
        with mock.patch.object(push, "check_checkout", side_effect=subprocess.CalledProcessError(1, ["git", "x"], "", "bad")):
            self.assertEqual(self.push(f"refs/heads/main {self.main} refs/heads/main {NONE}\n")[0], 1)

    def test_a_change_outside_the_sources_and_tests_mutates_nothing(self):
        head = self.commit("Package.swift")
        self.assertEqual(push.changed_core_sources(head, push.base(head, self.main, "origin")), [])

    def test_a_moved_test_mutates_the_sources_of_both_folders(self):
        self.commit("Sources/MerryCore/Features/Snow/Snow.swift", "Sources/MerryCore/Features/Ice/Ice.swift")
        self.commit("Tests/MerryCoreTests/Features/Snow/SnowTests.swift")
        start = self.git("rev-parse", "HEAD")
        (self.root / "MerryCore/Tests/MerryCoreTests/Features/Ice").mkdir(parents=True)
        self.git("mv", "MerryCore/Tests/MerryCoreTests/Features/Snow/SnowTests.swift", "MerryCore/Tests/MerryCoreTests/Features/Ice/")
        self.git("commit", "-q", "-m", "move")
        head = self.git("rev-parse", "HEAD")
        self.assertEqual(
            push.changed_core_sources(head, start),
            ["Sources/MerryCore/Features/Ice/Ice.swift", "Sources/MerryCore/Features/Snow/Snow.swift"],
        )

    def test_a_deleted_test_mutates_the_sources_it_covered(self):
        self.commit("Sources/MerryCore/Features/Snow/Snow.swift", "Tests/MerryCoreTests/Features/Snow/SnowTests.swift")
        start = self.git("rev-parse", "HEAD")
        self.git("rm", "-q", "MerryCore/Tests/MerryCoreTests/Features/Snow/SnowTests.swift")
        self.git("commit", "-q", "-m", "delete")
        head = self.git("rev-parse", "HEAD")
        self.assertEqual(push.changed_core_sources(head, start), ["Sources/MerryCore/Features/Snow/Snow.swift"])

    def test_a_name_with_an_accent_stays_as_it_is(self):
        head = self.commit("Sources/MerryCore/Café.swift")
        self.assertEqual(push.changed_core_sources(head, self.main), ["Sources/MerryCore/Café.swift"])

    def test_a_history_without_main_in_it_mutates_everything(self):
        self.git("switch", "-q", "--orphan", "cat")
        head = self.commit("Sources/MerryCore/Cat.swift")
        self.assertIsNone(push.base(head, NONE, "origin"))

    def test_an_unknown_start_without_main_is_unknown(self):
        self.git("update-ref", "-d", "refs/remotes/origin/main")
        self.assertIsNone(push.base(self.main, OLD, "origin"))

    def test_the_checkout_must_be_the_pushed_commit_without_changes(self):
        push.check_checkout(self.main)
        with self.assertRaises(push.PushError):
            push.check_checkout(NEW)
        (self.root / "stray.txt").write_text("x")
        with self.assertRaises(push.PushError):
            push.check_checkout(self.main)


if __name__ == "__main__":
    unittest.main()
