#!/usr/bin/env python3
"""Check the dependencies between feature folders against a checked-in config.

Each target lists, per folder (a node), the other folders it uses. The check reads the
production sources, collects the edges that actually exist, and fails when the code uses a
folder the config doesn't list, when the config lists a folder the code no longer uses, and
when the folders form a cycle. Folders named in `implicit` may be used by every node without
being listed, but their edges still count for the cycle check. See ADR 0002.

It also fails when a type in the app's Infrastructure serves a single feature, because that type
belongs in the feature's folder. See ADR 0011.
"""

from __future__ import annotations

import argparse
import re
import sys
import tomllib
from collections import defaultdict
from dataclasses import dataclass, field
from pathlib import Path

from swift_code import SWIFT_DECLARATION, SWIFT_PRIVATE, SWIFT_WORD, line_of, strip_swift

# What follows a type's name where code creates one, such as `SpeakerPlayer(` or `Box<Int>(`.
CREATION = re.compile(r"(?:<[^>{}()]*>)?\(")
# A type or an extension with the protocols it adopts, such as `final class SpeakerPlayer: SongPlayer {` or
# `extension Box<T>: Sendable where T: Sendable {`.
TYPE_HEADER = re.compile(
    r"\b(?P<kind>class|struct|enum|actor|protocol|extension)\s+(?P<name>[A-Za-z_]\w*)\s*(?:<[^>{]*>)?\s*"
    r"(?::\s*(?P<adopted>[^{]+))?\{"
)

ROOT = Path(__file__).resolve().parents[1]
EXAMPLES = 3
ADVICE = """\
Before you list a new dependency, check whether the code is in the right folder:
- Does another feature own it? Move it there.
- Do several features need it and none owns it, such as a helper or a view without a store? Move it to Shared, or to
  Infrastructure when it is a macOS adapter. Don't move a feature's own code or rules there only to avoid the dependency.
If the dependency is right, list it. For one between two features, say why it is needed in a comment above the section
of the feature that uses the other."""


def display(path: Path) -> str:
    """The path relative to the repository, for messages."""
    return str(path.relative_to(ROOT)) if path.is_relative_to(ROOT) else str(path)


@dataclass(frozen=True, order=True)
class Location:
    path: Path
    line: int

    def __str__(self) -> str:
        return f"{display(self.path)}:{self.line}"


@dataclass
class Target:
    """The nodes of one compilation target and the edges found between them."""

    name: str
    nodes: set[str] = field(default_factory=set)
    edges: dict[tuple[str, str], list[Location]] = field(default_factory=lambda: defaultdict(list))
    problems: list[str] = field(default_factory=list)
    # The node and the line of each top-level declaration.
    declarations: dict[str, tuple[str, Location]] = field(default_factory=dict)
    # The other nodes that use a top-level declaration for more than creating it, as App creates every adapter.
    users: dict[str, set[str]] = field(default_factory=lambda: defaultdict(set))
    # The protocols each type adopts where it is declared, and the node of each protocol.
    adopted: dict[str, list[str]] = field(default_factory=lambda: defaultdict(list))
    protocols: dict[str, str] = field(default_factory=dict)

    def add(self, source: str, target: str, location: Location) -> None:
        if source != target:
            self.edges[(source, target)].append(location)


@dataclass(frozen=True)
class Config:
    implicit: tuple[str, ...]
    uses: dict[str, tuple[str, ...]]


def node_of(relative: Path) -> str:
    """The node of a path under a target's source folder.

    Each folder under Features or Infrastructure is a node, every other top-level folder is
    one node, and a file at the top, belongs to App.
    """
    parts = relative.parts
    if len(parts) == 1:
        return "App"
    if parts[0] in {"Features", "Infrastructure"} and len(parts) > 2:
        return f"{parts[0]}/{parts[1]}"
    return parts[0]


# Edges from uses of top-level declarations in other folders.

CONFIG = ROOT / "feature-dependencies.toml"
SWIFT_TARGETS = {
    "Merrylights": "Sources/Merrylights",
    "MerryCore": "MerryCore/Sources/MerryCore",
}


def swift_top_level_names(code: str) -> list[tuple[str, int]]:
    """Names and offsets of the non-private declarations at brace depth 0."""
    depths = []
    depth = 0
    for char in code:
        depths.append(depth)
        if char == "{":
            depth += 1
        elif char == "}":
            depth = max(depth - 1, 0)
    names = []
    for match in SWIFT_DECLARATION.finditer(code):
        keyword_start = match.start("name")
        if depths[keyword_start] != 0 or SWIFT_PRIVATE.search(match.group("modifiers")):
            continue
        names.append((match.group("name"), keyword_start))
    return names


def extract_swift_target(name: str, root: Path) -> Target:
    target = Target(name)
    files = sorted(root.rglob("*.swift"))
    declared: dict[str, dict[str, Location]] = defaultdict(dict)
    stripped = {}
    for path in files:
        node = node_of(path.relative_to(root))
        target.nodes.add(node)
        text = path.read_text()
        code = strip_swift(text)
        stripped[path] = (node, text, code)
        for declared_name, offset in swift_top_level_names(code):
            declared[declared_name].setdefault(node, Location(path, line_of(text, offset)))
        for match in TYPE_HEADER.finditer(code):
            if match.group("kind") == "protocol":
                target.protocols[match.group("name")] = node
            elif match.group("adopted"):
                target.adopted[match.group("name")] += SWIFT_WORD.findall(match.group("adopted"))
    for declared_name, nodes in sorted(declared.items()):
        if len(nodes) > 1:
            places = ", ".join(f"{node} ({location})" for node, location in sorted(nodes.items()))
            target.problems.append(f"{name} declares {declared_name} in more than one folder: {places}. Rename one.")
        else:
            target.declarations[declared_name] = next(iter(nodes.items()))
    owners = {declared_name: node for declared_name, (node, _) in target.declarations.items()}
    for path, (node, text, code) in stripped.items():
        for match in SWIFT_WORD.finditer(code):
            used = owners.get(match.group())
            if used is None or used == node:
                continue
            # A lowercase name after a dot is a member, not the top-level function or constant.
            if match.group()[0].islower() and code[max(match.start() - 1, 0)] == ".":
                continue
            target.add(node, used, Location(path, line_of(text, match.start())))
            if not CREATION.match(code, match.end()):
                target.users[match.group()].add(node)
    return target


def extract_swift(app_root: Path) -> list[Target]:
    return [
        extract_swift_target(name, app_root / relative)
        for name, relative in SWIFT_TARGETS.items()
        if (app_root / relative).is_dir()
    ]

# Config loading, comparison, cycles and the report.


def parse_config(text: str) -> dict[str, Config]:
    data = tomllib.loads(text)
    return {name: config_section(section) for name, section in data.get("targets", {}).items()}


def config_section(section: dict) -> Config:
    nodes = section.get("nodes", {})
    return Config(
        implicit=tuple(section.get("implicit", [])),
        uses={name: tuple(node.get("uses", [])) for name, node in nodes.items()},
    )


def section_name(target: str, node: str) -> str:
    return f'[targets.{target}.nodes."{node}"]'


def with_examples(message: str, locations: list[Location]) -> str:
    lines = [message]
    lines.extend(f"    {location}" for location in sorted(set(locations))[:EXAMPLES])
    return "\n".join(lines)


def cycles(edges: set[tuple[str, str]]) -> list[list[str]]:
    """One cycle per strongly connected component with more than one node, as a closed path."""
    successors: dict[str, list[str]] = defaultdict(list)
    for source, target in sorted(edges):
        successors[source].append(target)
    index: dict[str, int] = {}
    low: dict[str, int] = {}
    stack: list[str] = []
    on_stack: set[str] = set()
    components: list[set[str]] = []

    def visit(node: str) -> None:
        index[node] = low[node] = len(index)
        stack.append(node)
        on_stack.add(node)
        for successor in successors[node]:
            if successor not in index:
                visit(successor)
                low[node] = min(low[node], low[successor])
            elif successor in on_stack:
                low[node] = min(low[node], index[successor])
        if low[node] == index[node]:
            component = set()
            while True:
                member = stack.pop()
                on_stack.discard(member)
                component.add(member)
                if member == node:
                    break
            if len(component) > 1:
                components.append(component)

    for node in sorted({node for edge in edges for node in edge}):
        if node not in index:
            visit(node)

    found = []
    for component in components:
        start = min(component)
        # Breadth-first search for the shortest way back to the start inside the component.
        paths = {start: [start]}
        queue = [start]
        while queue:
            node = queue.pop(0)
            for successor in successors[node]:
                if successor == start:
                    found.append(paths[node] + [start])
                    queue = []
                    break
                if successor in component and successor not in paths:
                    paths[successor] = paths[node] + [successor]
                    queue.append(successor)
    return sorted(found)


def unlisted(target: Target, config: Config) -> list[tuple[str, str]]:
    """The edges in the code that the config doesn't list, those of a folder without a section included."""
    return sorted(
        (source, used)
        for source, used in target.edges
        if used not in config.implicit and used not in config.uses.get(source, ())
    )


def check(target: Target, config: Config, config_path: Path) -> list[str]:
    name = display(config_path)
    problems = list(target.problems)
    for node in sorted(set(config.implicit) - target.nodes):
        problems.append(f"{name} makes {node!r} implicit, but no folder has that name. Remove it from implicit.")
    for node in sorted(target.nodes - config.uses.keys()):
        uses = ", ".join(f'"{used}"' for source, used in sorted(target.edges) if source == node and used not in config.implicit)
        problems.append(
            f"{name} has no section for the folder {node}. Add one:\n"
            f"    {section_name(target.name, node)}\n    uses = [{uses}]"
        )
    for node in sorted(config.uses.keys() - target.nodes):
        problems.append(f"{name} has {section_name(target.name, node)}, but no folder has that name. Remove the section.")

    found = {edge for edge in target.edges if edge[1] not in config.implicit}
    for source, used in unlisted(target, config):
        if source in config.uses:
            problems.append(
                with_examples(
                    f"{source} uses {used}, which {name} doesn't list."
                    " Is it needed, or does the code belong in another folder?"
                    f' If it is needed, add "{used}" to uses in {section_name(target.name, source)}.',
                    target.edges[(source, used)],
                )
            )
    for source, listed in sorted(config.uses.items()):
        for used in listed:
            section = section_name(target.name, source)
            if used in config.implicit:
                problems.append(f'{section} lists "{used}", which is implicit. Remove it.')
            elif (source, used) not in found and source in target.nodes:
                problems.append(f'{section} lists "{used}", but no file in {source} uses it. Remove it.')

    # Every other node may use an implicit node at any time, so those edges count for cycles too.
    implicit = set(config.implicit) & target.nodes
    graph = set(target.edges) | {(node, used) for node in target.nodes - implicit for used in implicit}
    for cycle in cycles(graph):
        edges = list(zip(cycle, cycle[1:]))
        lines = [f"The folders form a cycle: {' -> '.join(cycle)}. Remove one of these dependencies:"]
        for source, used in edges:
            where = min(target.edges[(source, used)]) if (source, used) in target.edges else f"{used} is implicit"
            lines.append(f"    {source} -> {used}: {where}")
        problems.append("\n".join(lines))
    return problems


def single_feature_adapters(targets: list[Target]) -> list[str]:
    """Types in the app's Infrastructure that serve one feature only. A type serves the app's features that use it and
    the features of MerryCore whose protocols it adopts. A feature has the same folder name in both targets."""
    by_name = {target.name: target for target in targets}
    app, core = by_name.get("Merrylights"), by_name.get("MerryCore")
    if app is None:
        return []
    problems = []
    for type_name, (node, location) in sorted(app.declarations.items()):
        if not node.startswith("Infrastructure/"):
            continue
        users = {user for user in app.users[type_name] if not user.startswith("Infrastructure/")}
        if core is not None:
            users |= {core.protocols[adopted] for adopted in app.adopted.get(type_name, []) if adopted in core.protocols}
        if len(users) == 1 and (feature := next(iter(users))).startswith("Features/"):
            problems.append(
                f"{type_name} ({location}) serves only {feature}. Move it to Sources/Merrylights/{feature}."
                " Infrastructure holds only what no single feature owns."
            )
    return problems


def check_all(targets: list[Target], configs: dict[str, Config], config_path: Path) -> list[str]:
    problems = single_feature_adapters(targets)
    name = display(config_path)
    names = {target.name for target in targets}
    for missing in sorted(configs.keys() - names):
        problems.append(f"{name} has a section for target {missing!r}, which doesn't exist. Remove it.")
    for target in targets:
        if target.name not in configs:
            problems.append(f"{name} has no config for target {target.name!r}. Add [targets.{target.name}].")
            continue
        problems.extend(check(target, configs[target.name], config_path))
    return problems


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--source", type=Path, default=ROOT, help="the folder that holds the targets")
    parser.add_argument("--config", type=Path, default=CONFIG, help="the config file")
    arguments = parser.parse_args(argv)
    try:
        configs = parse_config(arguments.config.read_text())
    except (OSError, tomllib.TOMLDecodeError) as error:
        print(f"Can't read {arguments.config}: {error}", file=sys.stderr)
        return 1
    targets = extract_swift(arguments.source)
    problems = check_all(targets, configs, arguments.config)
    for problem in problems:
        print(problem, file=sys.stderr)
    if any(unlisted(target, configs[target.name]) for target in targets if target.name in configs):
        print(f"\n{ADVICE}", file=sys.stderr)
    if problems:
        print(f"\n{len(problems)} feature dependency problem(s). See ADR 0002.", file=sys.stderr)
        return 1
    print(f"Feature dependencies match {display(arguments.config)}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
