import contextlib
import importlib.util
import io
import subprocess
import sys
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

    def test_files_without_anything_to_change_are_not_a_failure(self):
        log = "Muter wasn't able to discover any code it could mutation test."
        self.assertTrue(mutations.found_nothing(["Sources/MerryCore/Features/Carols/CarolBook.swift"], log))
        self.assertFalse(mutations.found_nothing([], log))
        self.assertFalse(mutations.found_nothing(["Cat.swift"], "error: build failed"))

    def test_a_run_without_mutants_proves_nothing(self):
        with self.assertRaises(mutations.MutationError):
            self.missed()


class StopTests(unittest.TestCase):
    def test_stops_a_grandchild_in_a_process_group_of_its_own(self):
        code = "import subprocess; p = subprocess.Popen(['sleep', '60'], start_new_session=True); print(p.pid, flush=True); p.wait()"
        process = subprocess.Popen([sys.executable, "-c", code], stdout=subprocess.PIPE, text=True)
        with process.stdout as output:
            grandchild = int(output.readline())
        self.assertTrue(mutations.is_running(grandchild))
        mutations.stop(process)
        self.assertFalse(mutations.is_running(grandchild))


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
        with self.assertRaises(SystemExit):
            coverage.percent(self.files("/Core/Tests/CatTests.swift"))


if __name__ == "__main__":
    unittest.main()
