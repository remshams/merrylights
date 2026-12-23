import importlib.util
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPTS = Path(__file__).resolve().parents[1]
# Scripts import modules such as swift_code.py from their own folder.
sys.path.insert(0, str(SCRIPTS))

import checked_commit


def load(name: str):
    """A script of the scripts folder as a module, such as load("pre-push.py")."""
    path = SCRIPTS / name
    spec = importlib.util.spec_from_file_location(path.stem.replace("-", "_"), path)
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


class RepositoryTestCase(unittest.TestCase):
    """Points the scripts at a small repository with one commit on main."""

    def setUp(self):
        # A hook in a worktree gets GIT_DIR, and git would then ignore the folder of this repository. The user's own git
        # settings, such as core.quotepath, would change what these tests see.
        clean = checked_commit.without_repository_variables(dict(os.environ))
        clean |= {"GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1"}
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name).resolve() / "repository"
        self.root.mkdir()
        # Outside the repository, so a check can write to it and leave the checkout clean.
        self.log = self.root.parent / "log"
        for patch in (mock.patch.dict(os.environ, clean, clear=True), mock.patch.object(checked_commit, "ROOT", self.root)):
            patch.start()
            self.addCleanup(patch.stop)
        self.git("init", "-q", "-b", "main")
        self.main = self.commit({"README.md": "Hi\n", "scripts/check.sh": self.script("check.sh")})

    def script(self, name: str, then: str = "exit 0") -> str:
        """A stand-in for a check, which notes that it ran."""
        return f"#!/bin/sh\necho {name} >>'{self.log}'\n{then}\n"

    def ran(self) -> list[str]:
        return self.log.read_text().split() if self.log.exists() else []

    def git(self, *arguments: str) -> str:
        return checked_commit.git("-c", "user.name=Test", "-c", "user.email=test@example.com", *arguments)

    def commit(self, files: dict[str, str]) -> str:
        for name, text in files.items():
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
            path.chmod(0o755)
        self.git("add", "--all")
        self.git("commit", "-q", "-m", "change")
        return self.git("rev-parse", "HEAD")
