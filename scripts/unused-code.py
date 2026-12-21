#!/usr/bin/env python3
"""Fail when the app or MerryCore declares something that no production code uses.

A declaration counts as used when its name appears in the code of either target anywhere besides the declaration
itself. Tests don't count, so a function that only a test calls is dead code. The check goes by name: when two
declarations share a name, both count as used. So it misses some dead code but never reports live code, apart from
names that only macOS calls, which `CALLED_BY_THE_SYSTEM` lists. Enum cases, initializers, subscripts and the second
name in `let a = 1, b = 2` aren't checked.
"""

from __future__ import annotations

import sys
from collections import Counter
from pathlib import Path

from swift_code import SWIFT_DECLARATION, SWIFT_WORD, line_of, strip_swift

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ["Sources/Merrylights", "Sources/MerrylightsWallpaper", "MerryCore/Sources/MerryCore"]

# Names that macOS uses through a protocol of its own, so no code of ours does. An override needs no
# entry, because the check skips every declaration that overrides.
CALLED_BY_THE_SYSTEM = {
    "Main",
    "accept",
    "animatableData",
    "applicationDidFinishLaunching",
    "applicationShouldHandleReopen",
    "applicationShouldTerminateAfterLastWindowClosed",
    "effectValue",
    "errorDescription",
    "makeCoordinator",
    # Fields that only the encoder of SettingsEntry reads, for macOS.
    "contentBadge",
    "isDownloaded",
    "isModificationDisabled",
    "refreshPolicy",
    "shouldHideItemLabels",
    "showInTopLevel",
}


def unused(code_by_file: dict[str, str]) -> list[str]:
    """`file:line name` for each declaration whose name appears nowhere else in the code."""
    uses = Counter(word for code in code_by_file.values() for word in SWIFT_WORD.findall(code))
    found = []
    for name, code in code_by_file.items():
        for match in SWIFT_DECLARATION.finditer(code):
            declared = match.group("name")
            if uses[declared] > 1 or declared in CALLED_BY_THE_SYSTEM or "override" in match.group("modifiers"):
                continue
            found.append(f"{name}:{line_of(code, match.start('name'))} {declared}")
    return found


def main(root: Path = ROOT) -> int:
    files = sorted(path for folder in SOURCES for path in (root / folder).rglob("*.swift"))
    found = unused({str(path.relative_to(root)): strip_swift(path.read_text()) for path in files})
    if not found:
        print(f"Production code uses every declaration in {len(files)} files.")
        return 0
    print("No production code uses these. Delete them, or add the code that should use them:", file=sys.stderr)
    for entry in found:
        print(f"    {entry}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
