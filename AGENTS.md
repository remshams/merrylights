# AGENTS.md

Merrylights is a macOS menu bar app in Swift and SwiftUI that decorates the screen for Christmas and New Year. It has no third-party dependencies. The [architecture document](docs/architecture/architecture.md) and the [decision records](docs/architecture/adr/README.md) explain why the code is the way it is.

## What the app must never do

- **Flash fast.** No light may flash more than twice a second, because fast flashes can trigger seizures ([ADR 0005](docs/architecture/adr/0005-never-flash-faster-than-twice-a-second.md)).
- Take a click, steal the focus or use much CPU. It runs all day on top of other work.
- Ask for a privacy permission before the user turns on what needs it.
- Use the network, accounts or telemetry.

## Design

- One person uses the app on their own Mac. It is a toy: jokes in the text are welcome, but a joke never hides what a control does.
- Rules, state and stores live in the `MerryCore` package, which must not import SwiftUI or AppKit. Views, drawing and macOS calls live in the app.
- Split code by feature, not by layer, and name it after the [domain language](docs/architecture/architecture.md#domain-language). A feature has the same folder name in the package and in the app.
- Write a number once in the code. Comments and tests use its name, such as `FrameRate.smooth`, instead of repeating it.
- When modules, dependencies, processes or external systems change, update the architecture document in the same change.
- Don't turn off a SwiftLint rule unless the user approves it.

## Before you finish

- Run `scripts/check.sh`. The pre-push hook runs it again. Never skip it with `--no-verify` or `LEFTHOOK=0`.
- After a change to `MerryCore` or its tests, run `scripts/mutation-tests.py` with the changed source files and the sources that changed tests cover. No push runs it, so write the result in the pull request.
- After a change to windows, controls, clicks, fades, saved settings or the launch, run `scripts/e2e-tests.py`. No push runs it either.
- After a visible change, look at the pictures from [`--snapshots`](docs/development.md#debug-builds). After a change to drawing or timing, compare `scripts/measure-usage.py` with the app installed before and after. If the app is closed, open it to measure and quit it afterwards.
- Before a merge, rebase onto origin's newest `main`, push, and run `scripts/mac-checks.py`. It posts the status `Mac checks`, which `main` requires. Never post it by hand.

To install the current version on this machine, run `python3 scripts/install-macos-app.py`. On a machine set aside for agent work, add `--no-launch`, because nothing there needs the app to stay open.

Add a line here only when no check can catch the mistake. Don't keep a table of rules here.
