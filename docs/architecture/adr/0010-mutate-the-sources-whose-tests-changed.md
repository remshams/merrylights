# 0010: mutate the sources whose tests changed

## Status

Partly replaced by [0020](0020-run-the-slow-tests-on-github-at-night.md)

## Date

2026-12-17

## Context

The pre-push hook mutated only the `MerryCore` sources a branch changed ([ADR 0008](0008-check-every-push-with-git-hooks.md)). A branch that changed only tests mutated nothing. When the property tests replaced examples, four tests lost something the examples had checked, and the hook didn't notice. Review found them. `AGENTS.md` asked agents to mutate the sources of changed tests by hand, and nothing made them.

The hook couldn't do it itself, because a test file didn't say which sources it covers. `CalendarAndShowTests.swift` held the tests of three features, and `WordingTests.swift` those of five.

## Decision

- The tests of `MerryCore` sit in the same folders as the sources they cover: `Tests/MerryCoreTests/Features/Carols` covers `Sources/MerryCore/Features/Carols`, and `Tests/MerryCoreTests/Contracts` covers `Sources/MerryCore/Contracts`.
- A push mutates the changed sources and every source in the folder of a changed or deleted test.
- A test outside such a folder, such as `Support.swift`, may cover any source, so a change to it mutates the whole package.

## Consequences

- A push that changes only tests now runs mutants, and takes minutes longer.
- A test of a feature goes in that feature's folder. A test that a feature's folder can't hold makes each change to it mutate the whole package, which is slow on purpose.
- Helpers that several features' tests share live in `Support.swift`, so changing one mutates everything.
