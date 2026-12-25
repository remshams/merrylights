#!/usr/bin/env python3
"""Fail when the docs name code or files that don't exist, or give numbers that belong in the code.

The docs name the owner of a rule or a number, such as `FrameRate.smooth`, instead of repeating it. When the code
moves or goes, the name in the docs keeps pointing at it. This check fails when a name in backticks, a relative link
or a participant of a sequence diagram names something that is gone:

- A link, or a name in backticks with a slash or a file extension, must be a file or folder. It may start at the
  document, at the repository root or in the code folder of either target. A file name without a folder, such as
  `check.sh`, may be anywhere.
- A name in backticks that starts with a capital letter, such as `Score` or `ToneLights.shortestRepeat`, must appear in
  the Swift code or be a folder. So must each participant of a sequence diagram.

A count such as "29 kinds of charms" is wrong as soon as somebody adds a charm, so the docs don't give one, also not in
a diagram.

A measure such as "20 frames a second" is wrong as soon as somebody changes the constant. The documents that explain the
code name the constant instead. The ones in `MAY_GIVE_MEASURES` are for people who use or build the app and need the number.
"""

from __future__ import annotations

import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# ADRs record what was true when they were written, so they may name code that is gone since. The ADR index links
# to each of them.
DOCS = [
    "AGENTS.md",
    "README.md",
    "docs/guide.md",
    "docs/development.md",
    "docs/architecture/architecture.md",
    "docs/architecture/adr/README.md",
]
MAY_GIVE_MEASURES = {"README.md", "docs/guide.md", "docs/development.md"}
# Where a path in the docs may start besides the document's folder, such as `Features/Carols`.
PATH_STARTS = ["", "Sources/Merrylights", "MerryCore/Sources/MerryCore", "MerryCore"]
# Names that are no file or code on purpose, with the reason.
NOT_IN_THE_REPOSITORY = {
    "NNNN-kebab-title.md": "the pattern for the name of a new ADR",
    "CGWindowList": "Apple's API that Desktop reads with CGWindowListCopyWindowInfo",
}
EXTENSIONS = {".swift", ".py", ".sh", ".toml", ".yml", ".md", ".metal", ".plist", ".html", ".json"}

CODE_SPAN = re.compile(r"`([^`\n]+)`")
LINK = re.compile(r"\]\(([^)\s#]+)(?:#[^)]*)?\)")
FENCE = re.compile(r"^```.*?^```", re.DOTALL | re.MULTILINE)
PARTICIPANT = re.compile(r"^\s*participant \w+ as ([A-Za-z0-9]+)\s*$", re.MULTILINE)
# `Type`, `Type.member` or `Type.member(label:)`.
SWIFT_NAME = re.compile(r"^([A-Z][A-Za-z0-9]*)(?:\.([A-Za-z][A-Za-z0-9]*))?(?:\([A-Za-z0-9_:]*\))?$")
PATH = re.compile(r"^[A-Za-z0-9_.\-/]+$")
# What the app has a list of, such as "24 different kinds of charms". The words may be on two lines. A number below four
# is a rule and not the length of a list, as in "two garlands, one for each occasion", and one before a month or a unit of time is
# no count either.
TIME = (
    r"(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec|january|february|march|april|june|july|august|september"
    r"|october|november|december|seconds|minutes|hours|days|weeks|years|frames)\b"
)
COUNT = re.compile(
    r"\b(?:[4-9]|\d{2,3}|four|five|six|seven|eight|nine|ten|eleven|twelve|dozen"
    r"|(?:thir|four|fif|six|seven|eigh|nine)teen|(?:twen|thir|for|fif|six|seven|eigh|nine)ty)\b\**\s+"
    rf"(?!{TIME})(?:different\s+)?(?:kinds\s+of\s+)?(?:(?!the\b)[a-z][\w-]*\s+){{0,2}}"
    r"(?:charms?|patterns|surprises|carols|instruments|garlands|folders)\b",
    re.IGNORECASE,
)
MEASURE = re.compile(
    r"\b(?:\d+(?:\.\d+)?|two|three|four|five|ten|fifteen|twenty|thirty|sixty)\**"
    r"(?:\s?(?:%|(?:fps|hz|ms|px)\b)"
    r"|[\s-]+(?:seconds?|milliseconds?|minutes?|hours?|frames|percent|pixels|times\s+(?:a|per)\s+second)\b)",
    re.IGNORECASE,
)
IDENTIFIER = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")


class Repository:
    def __init__(self, root: Path):
        self.root = root
        self.file_names: set[str] = set()
        self.names: set[str] = set()
        for folder, folders, files in os.walk(root):
            folders[:] = [name for name in folders if name not in {".git", ".build"}]
            self.names.update(folders)
            self.file_names.update(folders + files)
            for name in files:
                if name.endswith(".swift"):
                    self.names.update(IDENTIFIER.findall(Path(folder, name).read_text()))

    def has_path(self, text: str, doc: Path) -> bool:
        text = text.rstrip("/")
        if "/" not in text:
            return text in self.file_names
        return any((start / text).exists() for start in [doc.parent, *(self.root / start for start in PATH_STARTS)])

    def has_name(self, name: str | None) -> bool:
        return name is None or name in self.names


def problems_in(doc: Path, repository: Repository) -> list[str]:
    original = doc.read_text()
    text = FENCE.sub(lambda match: "\n" * match.group(0).count("\n"), original)

    def where(match: re.Match[str]) -> str:
        """The fence keeps its lines, so a match in either text has the line of the document."""
        return f"{doc.relative_to(repository.root)}:{match.string.count(chr(10), 0, match.start()) + 1}"

    found = []
    for match in PARTICIPANT.finditer(original):
        if not repository.has_name(match.group(1)):
            found.append(f"{where(match)} shows {match.group(1)}, which the code doesn't have.")
    for match in LINK.finditer(text):
        target = match.group(1)
        if "://" not in target and not target.startswith("mailto:") and not repository.has_path(target, doc):
            found.append(f"{where(match)} links to {target}, which doesn't exist.")
    for match in COUNT.finditer(original):
        count = " ".join(match.group().split())
        found.append(f'{where(match)} says "{count}". Leave the number out, because the next one added makes it wrong.')
    if str(doc.relative_to(repository.root)) not in MAY_GIVE_MEASURES:
        for match in MEASURE.finditer(original):
            measure = " ".join(match.group().split())
            found.append(
                f'{where(match)} says "{measure}". Name the constant that holds the number, such as `FrameRate.smooth`, or'
                " leave the number out."
            )
    for match in CODE_SPAN.finditer(text):
        name = match.group(1)
        if name in NOT_IN_THE_REPOSITORY:
            continue
        if PATH.match(name) and ("/" in name or Path(name).suffix in EXTENSIONS):
            if not repository.has_path(name, doc):
                found.append(f"{where(match)} names {name}, which doesn't exist.")
        elif swift := SWIFT_NAME.match(name):
            if not all(map(repository.has_name, swift.groups())):
                found.append(f"{where(match)} names `{name}`, which the code doesn't have.")
    return found


def main(root: Path = ROOT) -> int:
    repository = Repository(root)
    found = [problem for doc in DOCS if (root / doc).exists() for problem in problems_in(root / doc, repository)]
    if not found:
        print("The docs name only code and files that exist, and give no numbers that belong in the code.")
        return 0
    print("The docs don't match the code. Name what took the place of a name that is gone, or drop it:", file=sys.stderr)
    for problem in found:
        print(f"    {problem}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
