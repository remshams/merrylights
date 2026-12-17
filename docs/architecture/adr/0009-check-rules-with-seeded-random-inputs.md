# 0009: check rules with seeded random inputs

## Status

Proposed

## Date

2026-12-17

## Context

Most tests of `MerryCore` check a few inputs that someone picked. Several rules must hold for every input: the flash limit of [0005](0005-never-flash-faster-than-twice-a-second.md) for any song a user adds, the capacity of a garland's sides after any edit, the depth of snow on any ledge. Muter ([0007](0007-test-the-tests-with-mutants.md)) showed mutants that the picked inputs missed. A library such as SwiftCheck would add the first dependency.

## Decision

- `forAll` in the tests of `MerryCore` checks a rule for a list of edge cases, then for inputs that a generator makes from `SeededRandom`.
- Every test has a fixed seed. A run checks the same inputs every time, so Muter gives the same result twice.
- A generator makes the numbers that matter more likely, such as a repeat just under the shortest one the lights answer.
- When a mutant survives, the input that shows it becomes an edge case. Nobody tries seeds until one kills it.
- To look further, change a seed by hand. An input that breaks the rule becomes an edge case.
- An example stays when it shows an exact result or documents a case a reader would look up. An example a property covers goes.

## Consequences

- The inputs repeat on one toolchain. A new Swift release may change what `random(in:using:)` makes from a seed, so after an update the tests check other inputs.
- There is no shrinking. A failure names the whole input, so generators keep inputs small.
- Each property runs `forAll`'s default number of inputs unless it asks for another number, and Muter runs it once per mutant. A slow rule gets fewer inputs, not fewer edge cases.
- A property needs a rule that holds without knowing the exact answer. Wording, presets and the carol book stay examples.
