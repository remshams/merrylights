# AGENTS.md

Merrylights is a macOS menu bar app that decorates the screen for Christmas. It is written in Swift and SwiftUI and has no third-party dependencies.

## Project context

- One person uses the app on their own Mac. It has no accounts, network access or telemetry.
- It runs all day on top of other work. It must never take a click, steal the focus or use much CPU.
- It is a toy. Jokes in the text are welcome, but a joke never hides what a control does.

## Code organization

- Follow domain-driven design. Use the names from the [domain language](docs/architecture/architecture.md#domain-language) for types, functions and folders.
- Rules, state and stores live in the `MerryCore` package, which can't import SwiftUI or AppKit. Views, drawing and macOS calls live in the app ([ADR 0001](docs/architecture/adr/0001-keep-the-domain-in-a-package.md)).
- Split code by feature, not by technical layer. Don't add folders such as `Models/` or `Views/`.
- Folders in a target may depend on each other, but not in a cycle. List every dependency in `feature-dependencies.toml` by hand ([ADR 0002](docs/architecture/adr/0002-check-the-dependencies-between-features.md)).

## Rules and what enforces them

| Rule | Enforced by |
|---|---|
| Folders depend on each other only as `feature-dependencies.toml` lists, without cycles. | `scripts/feature-dependencies.py` |
| No light flashes more than twice a second ([ADR 0005](docs/architecture/adr/0005-never-flash-faster-than-twice-a-second.md)). | `TwinkleTests` in `MerryCore` |
| A frame of the decorations stays below a fixed cost, and calm scenes draw at most 7.5 a second ([ADR 0006](docs/architecture/adr/0006-draw-the-decorations-with-metal.md)). | `PerformanceTests` in `Tests/MerrylightsTests` |
| Songs the app ships are in the public domain. | Review. Give each carol its composer and year in `CarolBook.swift`. |
| Scenes split into `advance`, which changes state, and `sprites` or `draw`, which only describe the picture ([ADR 0003](docs/architecture/adr/0003-draw-everything-in-one-canvas-per-screen.md), [0006](docs/architecture/adr/0006-draw-the-decorations-with-metal.md)). | Review, with `--snapshots` |

## Before you finish

- Run `scripts/check.sh`. It must pass.
- For a visible change, run `--snapshots` (see the README) and look at the pictures.
- For a change to drawing or timing, install the app before and after and compare `scripts/measure-usage.py`. The tests can't see what the window server pays, or the cost of the windows.
- Always apply the `unslop` skill to text, including comments and commit messages.
- To install the current version on this machine, run `python3 scripts/install-macos-app.py`.
