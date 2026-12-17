import importlib.util
import subprocess
import tempfile
import unittest
from pathlib import Path


def load(name: str):
    path = Path(__file__).resolve().parents[1] / name
    spec = importlib.util.spec_from_file_location(path.stem.replace("-", "_"), path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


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
    def test_keeps_the_swift_sources_of_the_package(self):
        paths = [
            "Sources/MerryCore/Features/Twinkle/Twinkle.swift",
            "Tests/MerryCoreTests/TwinkleTests.swift",
            "Package.swift",
            "Sources/MerryCore/README.md",
        ]
        self.assertEqual(push.core_sources(paths), ["Sources/MerryCore/Features/Twinkle/Twinkle.swift"])

    def test_an_unknown_start_mutates_everything(self):
        self.assertIsNone(push.changed_core_sources(NEW, None))


class NoCommitTests(unittest.TestCase):
    def test_zeros_name_no_commit_in_both_hash_formats(self):
        self.assertTrue(push.is_none(NONE))
        self.assertTrue(push.is_none("0" * 64))
        self.assertFalse(push.is_none("0" * 39 + "1"))


class RepositoryTests(unittest.TestCase):
    """Runs the git questions against a small repository of its own."""

    def setUp(self):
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
        head = self.commit("Sources/MerryCore/Cat.swift", "Tests/MerryCoreTests/CatTests.swift")
        start = push.base(head, NONE, "origin")
        self.assertEqual(start, self.main)
        self.assertEqual(push.changed_core_sources(head, start), ["Sources/MerryCore/Cat.swift"])

    def test_a_moved_branch_starts_at_the_remote_commit(self):
        old = self.commit("Sources/MerryCore/Cat.swift")
        head = self.commit("Sources/MerryCore/Dog.swift")
        self.assertEqual(push.changed_core_sources(head, push.base(head, old, "origin")), ["Sources/MerryCore/Dog.swift"])

    def test_a_change_outside_the_sources_mutates_nothing(self):
        head = self.commit("Tests/MerryCoreTests/SnowTests.swift")
        self.assertEqual(push.changed_core_sources(head, push.base(head, self.main, "origin")), [])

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
