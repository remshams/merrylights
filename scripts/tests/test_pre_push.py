import importlib.util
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


class PushedBranchesTests(unittest.TestCase):
    def test_a_new_and_a_moved_branch_need_tests(self):
        lines = [f"refs/heads/cat {NEW} refs/heads/cat {NONE}\n", f"refs/heads/main {NEW} refs/heads/main {OLD}\n"]
        self.assertEqual(push.pushed_branches(lines), [(NEW, NONE), (NEW, OLD)])

    def test_a_deleted_branch_and_a_tag_need_none(self):
        lines = [f"(delete) {NONE} refs/heads/cat {OLD}", f"refs/tags/v1 {NEW} refs/tags/v1 {NONE}"]
        self.assertEqual(push.pushed_branches(lines), [])

    def test_a_push_that_is_up_to_date_lists_nothing(self):
        self.assertEqual(push.pushed_branches([]), [])


class CoreSourcesTests(unittest.TestCase):
    def test_keeps_the_swift_sources_of_the_package(self):
        paths = [
            "MerryCore/Sources/MerryCore/Features/Twinkle/Twinkle.swift",
            "MerryCore/Tests/MerryCoreTests/TwinkleTests.swift",
            "MerryCore/Package.swift",
            "Sources/Merrylights/App/HolidayRuntime.swift",
            "MerryCore/Sources/MerryCore/README.md",
        ]
        self.assertEqual(push.core_sources(paths), ["Sources/MerryCore/Features/Twinkle/Twinkle.swift"])

    def test_an_unknown_start_mutates_everything(self):
        self.assertIsNone(push.changed_core_sources(NEW, [OLD, None]))


class NoCommitTests(unittest.TestCase):
    def test_zeros_name_no_commit_in_both_hash_formats(self):
        self.assertTrue(push.is_none(NONE))
        self.assertTrue(push.is_none("0" * 64))
        self.assertFalse(push.is_none("0" * 39 + "1"))


if __name__ == "__main__":
    unittest.main()
