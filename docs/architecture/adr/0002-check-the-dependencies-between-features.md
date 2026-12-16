# 0002: check the dependencies between features

## Status

Proposed

## Date

2026-12-16

## Context

Swift compiles a target as one unit, so the compiler doesn't notice when two feature folders start to depend on each other. Time Tracker solved this with a checked list of dependencies.

## Decision

- `feature-dependencies.toml` lists every folder of both targets and the folders it uses.
- `scripts/feature-dependencies.py`, taken from Time Tracker and cut down to its Swift part, fails when the code and the list disagree or the folders form a cycle.
- `scripts/check.sh` runs it.

## Consequences

- A new dependency between features shows up as a change to the list.
- The check matches names. A local variable with the name of a top-level declaration in another folder counts as a use. Rename one of them.
- The script is a copy, so fixes in Time Tracker don't arrive by themselves.
