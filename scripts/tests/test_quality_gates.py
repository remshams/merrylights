import contextlib
import importlib.util
import io
import unittest
from pathlib import Path


def load(name: str):
    path = Path(__file__).resolve().parents[1] / name
    spec = importlib.util.spec_from_file_location(path.stem.replace("-", "_"), path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


mutations = load("mutation-tests.py")
coverage = load("core-coverage.py")


def mutant(line: int, outcome: str) -> dict:
    return {
        "testSuiteOutcome": outcome,
        "mutationPoint": {"mutationOperatorId": "SwapTernary", "position": {"line": line}},
    }


class MutationTests(unittest.TestCase):
    def missed(self, *mutants: dict) -> list[str]:
        with contextlib.redirect_stdout(io.StringIO()):
            return mutations.missed_mutants({"fileReports": [{"fileName": "Cat.swift", "appliedOperators": mutants}]})

    def test_a_failure_a_crash_and_a_hang_all_notice_the_mutant(self):
        self.assertEqual(self.missed(mutant(1, "failed"), mutant(2, "runtimeError"), mutant(3, "timeout")), [])

    def test_names_the_mutants_nobody_noticed(self):
        self.assertEqual(
            self.missed(mutant(1, "failed"), mutant(2, "passed"), mutant(3, "buildError")),
            ["Cat.swift:2 SwapTernary passed", "Cat.swift:3 SwapTernary buildError"],
        )

    def test_a_run_without_mutants_proves_nothing(self):
        with self.assertRaises(mutations.MutationError):
            self.missed()


class CoverageTests(unittest.TestCase):
    def files(self, *names: str) -> dict:
        lines = {"covered": 3, "count": 4}
        files = [{"filename": name, "summary": {"lines": lines}} for name in names]
        return coverage.line_coverage({"data": [{"files": files}]}, Path("/Core/Sources"))

    def test_counts_the_sources_and_not_the_tests(self):
        files = self.files("/Core/Sources/Cat.swift", "/Core/Tests/CatTests.swift")
        self.assertEqual(files, {"Cat.swift": (3, 4)})
        self.assertEqual(coverage.percent(files), 75)

    def test_a_report_without_sources_proves_nothing(self):
        with self.assertRaises(ValueError):
            coverage.percent(self.files("/Core/Tests/CatTests.swift"))


if __name__ == "__main__":
    unittest.main()
