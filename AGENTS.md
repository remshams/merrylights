# AGENTS.md

Merrylights is a macOS menu bar app that decorates the screen for Christmas and New Year. It is written in Swift and SwiftUI and has no third-party dependencies.

## Project context

- One person uses the app on their own Mac. It has no accounts, network access or telemetry.
- It asks for a privacy permission only when the user turns on what needs it, never at launch.
- It runs all day on top of other work. It must never take a click, steal the focus or use much CPU.
- It is a toy. Jokes in the text are welcome, but a joke never hides what a control does.

## Architecture documentation

Start with [the architecture document](docs/architecture/architecture.md). Use the `architecture-docs` skill to change it, and update it in the same change when modules, dependencies, processes or external systems change. The skill generates `architecture.html` from it. Never edit that file by hand. The [ADR index](docs/architecture/adr/README.md) records decisions.

## Code organization

- Follow domain-driven design. Use the names from the [domain language](docs/architecture/architecture.md#domain-language) for types, functions and folders.
- Rules, state and stores live in the `MerryCore` package, which can't import SwiftUI or AppKit. Views, drawing and macOS calls live in the app ([ADR 0001](docs/architecture/adr/0001-keep-the-domain-in-a-package.md)).
- Split code by feature, not by technical layer. Don't add folders named after a layer, such as Models or Views. A feature can have a folder in `MerryCore/Sources/MerryCore/Features` for its rules and one in `Sources/Merrylights/Features` for its views and adapters. When it has both, they have the same name. When you change one, look at the other.
- A page of the main window is a view named like `LightsPage`, with Page at the end, in the folder of its feature. No other view's name ends that way.
- A macOS adapter that serves one feature goes in that feature's folder in the app. `Infrastructure` holds only what no single feature owns.
- Folders in a target may depend on each other, but not in a cycle. List every dependency in `feature-dependencies.toml` by hand ([ADR 0002](docs/architecture/adr/0002-check-the-dependencies-between-features.md)).

## Rules and what enforces them

| Rule | Enforced by |
|---|---|
| Folders depend on each other only as `feature-dependencies.toml` lists, without cycles. | `scripts/feature-dependencies.py` |
| `Infrastructure` holds no type that serves a single feature. | `scripts/feature-dependencies.py` |
| Production code uses every declaration. Delete what a change leaves behind. | `scripts/unused-code.py` |
| The docs don't count what the code lists, such as charms, garlands or patterns. | `scripts/doc-references.py` |
| `architecture.html` shows the current `architecture.md`, also after a rebase. | `scripts/architecture-page.py`, which needs the `architecture-docs` skill |
| The docs name only code and files that exist. ADRs are left out, because they record what was true when they were written. | `scripts/doc-references.py` |
| A test of `MerryCore` sits in the folder of the sources it covers, such as `Tests/MerryCoreTests/Features/Carols` ([ADR 0010](docs/architecture/adr/0010-mutate-the-sources-whose-tests-changed.md)). | Review. The folder tells you which sources to mutate after a change to a test. |
| No light flashes more than twice a second ([ADR 0005](docs/architecture/adr/0005-never-flash-faster-than-twice-a-second.md)). | The compiler: `Twinkle` hands the app a `LightSignal`, and only `FlashLimit` makes a brightness of it. Whatever dims a light, such as a fade, goes into the signal and not on top of the limited brightness. The limit covers the light of a charm, not how see-through its picture is. `FlashLimitTests` in `MerryCore` for any signal, and `GarlandSceneTests` in `Tests/MerrylightsTests` for what the garland draws, with a pattern that jumps, a dragged size and a tapped fade shortcut. The limit holds a light back, which looks like a stutter, so each source stays calm by itself too while its settings stay the same: `TwinkleTests` in `MerryCore` for patterns, also while the tempo changes, and carols, `FlashTests` in `MerryCore` for the music of other apps and the handover between music box, other apps and twinkling, and for the garland of another occasion that takes over, `SideFadeTests` in `MerryCore` for the fade of a side under the pointer, `SurpriseTests` and `StoppedSurpriseTests` in `Tests/MerrylightsTests` for surprises that dim the lights and give them back when the user stops one. Fireworks are no light of the garland, so `FlashLimit` never sees them. `SkyFlashes` in `Tests/MerrylightsTests` counts the bursts of a timetable and the flashes of all rockets together, and `FireworksTests` and `NightShowTests` run both. A new timetable for rockets needs both tests too. |
| An average frame of what shows for a long time stays below a fixed cost, and the overlay draws at `FrameRate.smooth` or not at all unless something that shows moves fast. Don't go lower to save power, because then the motion jumps ([ADR 0006](docs/architecture/adr/0006-draw-the-decorations-with-metal.md)). | `PerformanceTests` in `Tests/MerrylightsTests`. They check the cost only on a real Mac, so the pre-push hook does and GitHub doesn't. Find out what made the frames more expensive before you raise a limit. For surprises and other short changes, review. |
| The sprite shader compiles and has a case for every `Sprite.Kind`. | Every test in `Tests/MerrylightsTests` that draws. The build doesn't notice. |
| A test never reads the real pointer, mouse button, windows or Reduce Motion, because Macs differ and somebody may use this one meanwhile. | The compiler: `HolidayRuntime` and `OverlayController` need a `DesktopReader`. SwiftLint, `desktop_read_directly` |
| macOS asks for the audio permission only after the user turned on "Sing along with other apps". | `ListeningStoreTests` and `SeasonTests` in `MerryCore` |
| A setting is never nil, because nil isn't saved. | An assertion in `PreferenceStorage.load` |
| A view that shows something about today changes at midnight. | SwiftLint, `today_in_a_view` |
| `View.cgImage` is the only way to turn a view into an image. | SwiftLint, `image_of_a_view` |
| A test of `MerryCore` fails without crashing, because Muter counts a crash in a test as a build error. Use `try #require` instead of `!`. | SwiftLint, `crash_in_a_test`, for force unwraps. Review for other crashes, such as an index out of range. |
| The tests of `MerryCore` run enough of its lines. The minimum is in `scripts/core-coverage.py`. | `scripts/check.sh` |
| Every push passes `scripts/check.sh` ([ADR 0008](docs/architecture/adr/0008-check-every-push-with-git-hooks.md)). | `lefthook.yml` and `scripts/pre-push.py`. `--no-verify` skips them, so don't use it. |
| A pull request merges only when its newest commit has the status `Mac checks`, and only `scripts/mac-checks.py` posts it ([ADR 0021](docs/architecture/adr/0021-report-the-checks-from-a-mac-of-our-own.md)). | The branch protection of `main` requires the status. It can't tell who posted it, so never post it by hand. |
| A test of `MerryCore` fails when the code it covers breaks ([ADR 0007](docs/architecture/adr/0007-test-the-tests-with-mutants.md)). | `scripts/mutation-tests.py`. You run it on what you changed, and `.github/workflows/nightly.yml` runs it on the whole package every night ([ADR 0020](docs/architecture/adr/0020-run-the-slow-tests-on-github-at-night.md)). |
| A test fails when it has nothing to measure. | Review. Break the code once and watch the new test fail. |
| The end-to-end tests in `Tests/MerrylightsUITests` check what only the running app shows: focus, windows, clicks, controls and what survives a relaunch. What a setting does belongs in the tests of `MerryCore` ([ADR 0012](docs/architecture/adr/0012-test-the-running-app-on-the-screen.md)). | Review |
| A page's controls are listed in `MainWindowTests`. Add a control there when a page gets one, and take it out when it goes. | `MainWindowTests` fails for a control that is gone, at night or when you run `scripts/e2e-tests.py`. Review for a new one. |
| A script that shows the app on the screen or measures it takes the lock in `scripts/screen.py`, because several checkouts and projects share the screen. Time Tracker's UI tests take the same lock, so don't move it on one side only. | Review |
| A rule that must hold for every input runs on seeded random inputs with `forAll`, after its edge cases. Fix a surviving mutant with an edge case, never with another seed ([ADR 0009](docs/architecture/adr/0009-check-rules-with-seeded-random-inputs.md)). | Review |
| A number has one owner in the code. Docs, comments and tests name the owner, such as `FrameRate.smooth`, and don't repeat the number. If the owner is `private`, make it internal so the test can name it. Measurements in an ADR are fine. | Review. A literal check can't tell a copied number from a test's own input. `scripts/doc-references.py` catches an owner that is gone. |
| Songs the app ships are in the public domain. | Review. Give each carol its composer and year in `CarolBook.swift`. |
| Scenes split into `advance`, which changes state, and `sprites` or `draw`, which only describe the picture ([ADR 0003](docs/architecture/adr/0003-draw-everything-in-one-canvas-per-screen.md), [0006](docs/architecture/adr/0006-draw-the-decorations-with-metal.md)). | Review, with `--snapshots` |

An exception to a SwiftLint rule goes on its line with a reason, an expiry date and the user's approval. Don't approve one yourself.

## Before you finish

- Run `scripts/check.sh`. It must pass. The pre-push hook runs it again. Don't skip it with `--no-verify` or `LEFTHOOK=0`.
- For a change to `MerryCore` or its tests, run `scripts/mutation-tests.py` with the changed source files, or with the sources that changed tests cover, such as `Sources/MerryCore/Features/Twinkle/Twinkle.swift`. Without arguments it tests the whole package, which takes a while ([ADR 0007](docs/architecture/adr/0007-test-the-tests-with-mutants.md)). Every mutant must be noticed. Add a test for one that isn't. If no input can show the difference, make the code simpler. For a test outside a source folder, such as `Support.swift`, mutate the sources that use it. It builds Muter first when a worktree has none. Nothing runs these tests at a push, so run them before the pull request is ready and write the result in it.
- For a visible change, run `--snapshots` (see [the development guide](docs/development.md)) and look at the pictures.
- For a change to drawing or timing, install the app before and after and compare `scripts/measure-usage.py`. The tests can't see what drawing with Metal and the window server cost, or the cost of the windows.
- Always apply the `unslop` skill to text, including comments and commit messages.
- For a change to a window, a page or its controls, the panel, how the garland fades or lets clicks through, how settings are saved, or what the app does at launch, run `scripts/e2e-tests.py`. The hook doesn't, and otherwise the tests run only at night on `main` ([ADR 0020](docs/architecture/adr/0020-run-the-slow-tests-on-github-at-night.md)). The script takes over the pointer for about two minutes and waits while another copy of the app is on the screen. To run them on GitHub instead, push the branch and start `gh workflow run nightly.yml --ref <branch>`.
- To merge a pull request, follow [the merge steps](#merge-a-pull-request).
- To install the current version on this machine, run `python3 scripts/install-macos-app.py`.

## Merge a pull request

GitHub runs no checks on a pull request or on `main`. A Mac of ours runs them and reports the result as the commit status `Mac checks` ([ADR 0021](docs/architecture/adr/0021-report-the-checks-from-a-mac-of-our-own.md)).

1. Rebase the branch onto origin's newest `main`.
2. Push it with the hooks installed. The pre-push hook runs `scripts/check.sh` and records the commit when it passes.
3. Run `scripts/mac-checks.py`. It posts the status for the recorded commit. Without a record it runs `check.sh` first.
4. Merge when `Mac checks` is green on the newest commit and the branch is still up to date with `main`.

- A new commit needs a new status, and so does a rebase. When another pull request merges first, start again at step 1.
- A branch that changes only `README.md` and images in `docs/screenshots` that it shows needs no `check.sh`. `mac-checks.py` then checks only the names in the docs, so it also works on Linux. Push from a clone without the hooks there, because `check.sh` needs macOS.
- Never run code from an outside contributor on a Mac of ours before somebody has read all of it. That includes `check.sh`, the hooks and `mac-checks.py` in a checkout of their branch, because the branch can change those too. Read it again after each new commit.
