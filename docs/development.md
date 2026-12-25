# Work on Merrylights

## Git hooks

Install the git hooks once per clone:

```sh
brew install lefthook
lefthook install
```

A commit then checks the format, the lint rules, the folder dependencies, unused code and the names and counts in the docs. A push runs `scripts/check.sh`, which takes about a minute. The hook records a commit that passed, and `scripts/mac-checks.py` reports it to GitHub, which a merge needs ([ADR 0021](architecture/adr/0021-report-the-checks-from-a-mac-of-our-own.md)). The mutation tests and the end-to-end tests run on GitHub every night on `main`, and for another branch with `gh workflow run nightly.yml --ref <branch>`. Push one branch at a time, from a clean checkout of that branch.

`check.sh` needs macOS, so don't install the hooks in a clone on Linux.

## Scripts

```sh
scripts/check.sh              # length of AGENTS.md, format, lint, folder dependencies, unused code, names in the docs, the architecture page, tests with coverage and a Debug build
scripts/mac-checks.py         # report to GitHub that the pushed commit passed check.sh, and run it first if it hasn't
scripts/lint.sh [files]       # format and lint rules only, of the given Swift files or of all
scripts/install-muter.py      # build the mutation testing tool, which mutation-tests.py also does when it's missing
scripts/mutation-tests.py     # break MerryCore in small ways and see whether the tests notice
scripts/e2e-tests.py          # launch the app and click through it on the screen, which takes the pointer for two minutes
scripts/measure-usage.py      # CPU use of the running app and macOS's window server
scripts/make-icon.sh          # draw the app icon again
```

## Editor

For Swift language support in editors that use sourcekit-lsp, such as Zed, run this once per clone or worktree, and again after adding a target:

```sh
brew install xcode-build-server
scripts/setup-editor.sh       # build every target and tell the editor their compiler flags
```

## Debug builds

A Debug build can draw its own pictures, which needs no screen recording permission:

```sh
app=.build/xcode/Build/Products/Debug/Merrylights.app/Contents/MacOS/Merrylights
$app --snapshots snapshots    # every page, every surprise, every garland, every charm
$app --film cat snapshots/cat # the frames of one surprise, 30 a second
$app --film cat@5 snapshots/cat # the same, stopped after 5 seconds
```

A Debug build needs 10 to 20 seconds before a carol starts, and longer for a big MIDI file, because the synthesizer runs without optimization. Listen in the Release build that `scripts/install-macos-app.py` installs, where a carol takes about a tenth of a second.

Read [AGENTS.md](../AGENTS.md) for the rules and [the architecture document](architecture/architecture.md) for the design.
