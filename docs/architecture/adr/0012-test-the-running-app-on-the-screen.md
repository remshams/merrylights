# 0012: test the running app on the screen

## Status

Partly replaced by [0018](0018-run-the-end-to-end-tests-at-night.md)

## Date

2026-12-18

## Context

The tests of `MerryCore` cover the rules, and `MerrylightsTests` cover the cost of drawing. Nothing put the app together the way it runs: under XCTest, `AppDelegate` skips `HolidayRuntime.start`, so no test saw the status item, the overlay's windows, the main window or the real settings. A view that needs a store the environment lacks crashes, and the build doesn't notice. The promises the app makes, never taking a click or the focus, had no test at all.

The tests push from one Mac, which also runs agents. Several checkouts on it build, install and run the app at the same time, and they all share one screen.

## Decision

- A UI test target, `MerrylightsUITests`, launches the app with XCUITest and checks what only the running app shows: the focus after launch, the status item and the panel, every page and its controls, the garland on the screen, a click on a charm that reaches the window behind it, the window at the first launch and the settings after a relaunch. It doesn't check what a setting does.
- A shared scheme of its own keeps it out of the tests that `check.sh` runs. `check.sh` only builds it.
- The scheme tests the build configuration `DebugEndToEnd`, a copy of Debug in which the app has the bundle identifier `dev.remshams.merrylights.e2e`. Its name contains Debug because only then does Xcode build the `MerryCore` package without optimization and with its assertions. The tested app never reads or writes the installed app's settings, including the window frames macOS keeps there, and its login item is its own.
- Each launch starts as a new user with `Merrylights --isolated <name>`, which keeps its settings and files apart, so no test sees what another changed. `scripts/e2e-tests.py` deletes the settings and files of the tested build after the run.
- Each push runs `scripts/e2e-tests.py` after the mutation tests. A Mac without the permission for Xcode to control the screen fails the push.
- `scripts/screen.py` holds a lock on the screen that `e2e-tests.py`, `install-macos-app.py` and `measure-usage.py` take. Before its tests, `e2e-tests.py` waits up to ten minutes until no other copy of the app is on the screen, then quits the installed app and starts it again afterwards. A copy that draws snapshots off the screen doesn't count.
- The tests find a garland on the screen by comparing pictures with the lights on and off, and count only colorful changes, so snow doesn't count.
- How the settings reach the overlay, the drag text of the Workshop and the conversion of the pointer are unit tests in `MerrylightsTests`, because they need no screen.

## Consequences

- A push takes about two and a half minutes longer, and for that time the tests take over the pointer and the keyboard.
- An agent that starts the app by hand, outside the scripts, can still get in the way. The failure message says when another copy is on the screen.
- A drag that XCUITest makes neither moves a window nor starts a drag and drop session. The Workshop's drag and drop is covered only by unit tests, and the click-through test zooms the window instead of moving it.
- The page test lists the controls of each page. Adding or removing a control means changing that list.
- The nightly tests that change the system, such as dark mode, display sleep and the login item, are left for a later change.
