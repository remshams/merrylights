# 0011: check what agents leave behind

## Status

Proposed

## Date

2026-12-17

## Context

Agents write most of the code. The history shows three mistakes that came back after review had caught them:

- A change left code behind that nothing used anymore. Seven commits removed such code later, among them `isBrisk`, `skipMissed`, `rest` and `ScreenWatch`.
- The docs kept naming code or files that were gone. After `ScreenWatch` went, `architecture.md` still showed it and linked to its script.
- Adapters that served one feature sat in `Infrastructure`. PR #2 moved four of them.

`AGENTS.md` had a rule for the last one, and review had to enforce it.

## Decision

`check.sh` and the commit hook run three more checks. All of them read the code by name, without a compiler, so they need no build and finish in well under a second.

- `scripts/unused-code.py` fails when no production code uses a declaration's name. Tests don't count. A name that two declarations share counts as used, so the check misses some dead code but never reports live code. Names that only macOS calls are listed in the script.
- `scripts/doc-references.py` fails when `AGENTS.md`, the README, `architecture.md` or the ADR index name code or files that don't exist. ADRs are left out, because they record what was true when they were written.
- `scripts/feature-dependencies.py` fails when a type in the app's `Infrastructure` serves one feature: only that feature uses it, or it adopts a protocol of that feature in `MerryCore`. Creating it in `HolidayRuntime` doesn't count. The rule shares the script with [ADR 0002](0002-check-the-dependencies-between-features.md) because it needs the same reading of the code.

SwiftLint's `unused_declaration` needs a build log, takes about a minute, and skips `public` declarations, so it would have missed `isBrisk`. Periphery is deprecated in Homebrew, because its repository is archived.

## Consequences

- Each check names the file and line, and what to do.
- A method that macOS calls through a protocol, such as a delegate method, needs an entry in `CALLED_BY_THE_SYSTEM`. An override needs none.
- A doc that must name something that is no file or code, such as a pattern, needs an entry in `NOT_IN_THE_REPOSITORY` with its reason.
