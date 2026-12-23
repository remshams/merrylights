#!/usr/bin/env python3
"""Report to GitHub whether the checked-out commit passed check.sh, as the commit status that a merge needs.

Push the commit first. The pre-push hook records a commit that passed, and this script then only reports it. Without a
record it runs check.sh, which needs macOS. A branch that changes only the README and its images needs no check.sh, so
any machine can report it.
"""

import re
import subprocess
import sys

import checked_commit
from checked_commit import CheckError, git, passes, passes_check_sh, record

# The branch protection of main requires a status with this name.
CONTEXT = "Mac checks"
README_IMAGE = re.compile(r"!\[[^\]]*\]\((docs/screenshots/[^)\s]+\.png)\)")


def github(path: str, **fields: str) -> None:
    """Calls GitHub's API for this repository, whose name gh fills in. Fields make it a POST."""
    options = [option for name, value in fields.items() for option in ("-f", f"{name}={value}")]
    command = ["gh", "api", "--silent", "repos/{owner}/{repo}/" + path, *options]
    result = subprocess.run(command, cwd=checked_commit.ROOT, capture_output=True, text=True)
    if result.returncode:
        raise CheckError(f"GitHub refused {path}: {result.stderr.strip()}")


def require_on_github(commit: str) -> None:
    try:
        github(f"git/commits/{commit}")
    except CheckError as error:
        if "HTTP 404" in str(error):
            raise CheckError(f"{commit} isn't on GitHub yet. Push it first.") from None
        raise


def changes_only_the_readme(commit: str) -> bool:
    """Whether the branch changes nothing but the README and images that it shows. check.sh reads neither, except for
    the names in the README. Any other path may matter to a build or a test."""
    readme = checked_commit.ROOT / "README.md"
    if not readme.is_file():
        return False
    base = git("merge-base", "refs/remotes/origin/main", commit)
    listing = git("diff-tree", "-r", "-z", "--name-only", base, commit)
    changed = {path for path in listing.split("\0") if path}
    return bool(changed) and changed <= {"README.md", *README_IMAGE.findall(readme.read_text())}


def result(commit: str) -> tuple[bool, str]:
    """Whether the commit passed, and the text that GitHub shows with it."""
    if record(commit).exists():
        return True, "check.sh passed before on a Mac"
    if changes_only_the_readme(commit):
        passed = passes(commit, sys.executable, "scripts/doc-references.py")
        return passed, f"Only the README changed, and doc-references.py {'passed' if passed else 'failed'}"
    if sys.platform != "darwin":
        raise CheckError(
            "This commit has no recorded pass and doesn't change only the README, so it needs check.sh on macOS. "
            "If it does change only the README, run git fetch, because the comparison starts at your copy of origin's main."
        )
    passed = passes_check_sh(commit)
    return passed, f"check.sh {'passed' if passed else 'failed'} on a Mac"


def main() -> int:
    try:
        commit = git("rev-parse", "HEAD")
        require_on_github(commit)
        passed, description = result(commit)
        state = "success" if passed else "failure"
        github(f"statuses/{commit}", state=state, context=CONTEXT, description=description)
    except CheckError as error:
        print(f"mac-checks: {error} No status was posted.", file=sys.stderr)
        return 1
    print(f"{CONTEXT}: {state} for {commit}. {description}.")
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
