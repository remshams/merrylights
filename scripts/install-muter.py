#!/usr/bin/env python3
"""Build the pinned Muter, which scripts/mutation-tests.py needs.

The pin is a commit, because release 17 reports mutants as missed that the tests notice. To update it, change REVISION
and SHA256 and run scripts/mutation-tests.py on the whole package.
"""

import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request


ROOT = Path(__file__).resolve().parents[1]
REVISION = "9f6c47f2180bd4c50f67a5e014c55d8dc3d24e03"
SHA256 = "ea906000bd18caaeaf97e5ee39e1178fd659a71054ac55b1438fcc535f3d4269"
URL = f"https://codeload.github.com/muter-mutation-testing/muter/tar.gz/{REVISION}"
OUTPUT = ROOT / ".build/swift-tools"


def unpack(archive: Path, destination: Path) -> None:
    if hashlib.sha256(archive.read_bytes()).hexdigest() != SHA256:
        raise ValueError("Muter source archive checksum does not match the pinned revision")
    with tarfile.open(archive) as source:
        source.extractall(destination, filter="data")


def install() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="muter-install-") as temporary:
        directory = Path(temporary)
        archive = directory / "source.tar.gz"
        print(f"Downloading Muter {REVISION}", flush=True)
        with urllib.request.urlopen(URL, timeout=60) as response:
            with archive.open("wb") as target:
                shutil.copyfileobj(response, target)
        unpack(archive, directory)
        source = directory / f"muter-{REVISION}"
        build = ["swift", "build", "--package-path", str(source), "--scratch-path", str(OUTPUT / "muter-build")]
        subprocess.run([*build, "--force-resolved-versions", "--product", "muter"], check=True)
        binaries = subprocess.check_output([*build, "--show-bin-path"], text=True).strip()
        # Not copy2: mutation-tests.py compares the time of the installation with this script's.
        shutil.copy(Path(binaries) / "muter", OUTPUT / "muter.new")
        os.replace(OUTPUT / "muter.new", OUTPUT / "muter")
        print(f"Installed {OUTPUT / 'muter'}")


def main() -> int:
    try:
        install()
    except (OSError, ValueError, tarfile.TarError, subprocess.CalledProcessError) as error:
        print(f"Muter installation failed: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
