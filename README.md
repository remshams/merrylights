# Merrylights

Christmas lights for the edge of your Mac's screen, in the spirit of the blinking bulbs that hung around Mac desktops in the 1990s.

https://github.com/user-attachments/assets/f8738056-f441-4943-b34e-a0b6856c8c64

![The night show with a snowy village and the garland around it](docs/screenshots/night-show.png)

![The workshop, where you build a garland](docs/screenshots/workshop.png)

## What it does

Most of it in 30 seconds:

https://github.com/user-attachments/assets/1fc7414b-eb08-4857-98e9-9bf60f4d6de9

- **Lights.** 24 kinds of charms hang on a cable around every screen, inside the menu bar and the Dock. Eight flashing patterns, none faster than two flashes a second. When the pointer is over a side of the garland, that side fades so you can see what's behind it. Hold ⌃⌥⌘G in any app to fade every charm, or tap it twice to keep them faded until the next press. The Lights page lets you record other keys and set how faint a faded charm gets.
- **Workshop.** Drag charms into the boxes around a little screen to build your own garland, or drop in your own pictures. Six garlands come ready-made.
- **Music box.** Public-domain carols, English and German, played note by note on a music box, handbells or a 1995 sound card. With the "Sing along" pattern each light has a note and glows when the carol plays it. Turn on "Sing along with other apps" on the Lights page and the lights also follow Apple Music, Spotify or a video in the browser. You can add your own MIDI files, up to ten minutes long, and shuffle the playlist. The song shows up as Now Playing in the menu bar and in Control Center, and the media keys and headphone buttons pause it, skip it or go back.
- **Snow.** It settles on your windows and on the ground, and rides along when you move one. Shake a window to knock the snow off, like your boots at the door. Sweep the ground with a fast pointer, or dive onto it, and the snow there flies. Shake the pointer for a blizzard. If falling snow makes you motion sick, "Calm snow" keeps a few slow flakes at the sides of the screen.
- **Surprises.** They turn up by themselves. No list here, that would spoil it.
- **Advent calendar.** 24 doors, one a day.
- **Night show.** A snowy village takes over the screen after a few idle minutes. Any key or click ends it. It can play the carols too, which is off at first.
- **Dark mode.** The lights, the snow or both can follow it: on when the Mac goes dark, off when it goes light. Choose on the Settings page.
- **1995 pixels.** Draws every charm as a 32-pixel icon in 216 colors.

The app needs no privacy permission, with one exception: "Sing along with other apps" is off at first, and macOS asks whether Merrylights may record the system's sound when you turn it on. The app only listens for musical notes. It doesn't record, save or send any sound, music or speech. It listens only while another app plays sound and stops when an app uses a microphone, for example in a call, or when you mute the Mac. macOS shows its recording indicator in the menu bar meanwhile. An app without a signing certificate is a new app to macOS after each update, so the switch is off again then.

![A garland of bulbs, baubles, trees and snowmen around the screen, with snow falling and settled on a window and on the ground](docs/screenshots/lights-and-snow.png)

![A shaken window throws its snow off](docs/screenshots/shake-off-the-snow.png)

Clicks always go through the decorations to what is behind them. With Reduce Motion turned on, surprises only play when you ask for one. Full-screen apps stay undecorated.

## Install

You need macOS 27 and Xcode 27.

```sh
python3 scripts/install-macos-app.py
```

This builds a Release version, puts it at `~/Applications/Merrylights.app` and starts it. Look for the light bulb in the menu bar. Open the app a second time to bring up its window.

## Work on it

Install the git hooks once per clone:

```sh
brew install lefthook
lefthook install
```

A commit then checks the format, the lint rules, the folder dependencies, unused code and the names in the docs. A push runs `scripts/check.sh`, which takes about a minute. GitHub runs it again for each pull request. The mutation tests and the end-to-end tests run there every night on `main`, and for another branch with `gh workflow run nightly.yml --ref <branch>`. Push one branch at a time, from a clean checkout of that branch.

```sh
scripts/check.sh              # format, lint, folder dependencies, unused code, names in the docs, tests with coverage and a Debug build
scripts/lint.sh [files]       # format and lint rules only, of the given Swift files or of all
scripts/install-muter.py      # build the mutation testing tool, which mutation-tests.py also does when it's missing
scripts/mutation-tests.py     # break MerryCore in small ways and see whether the tests notice
scripts/e2e-tests.py          # launch the app and click through it on the screen, which takes the pointer for two minutes
scripts/measure-usage.py      # CPU use of the running app and macOS's window server
scripts/make-icon.sh          # draw the app icon again
```

For Swift language support in editors that use sourcekit-lsp, such as Zed, run this once per clone or worktree, and again after adding a target:

```sh
brew install xcode-build-server
scripts/setup-editor.sh       # build every target and tell the editor their compiler flags
```

A Debug build can draw its own pictures, which needs no screen recording permission:

```sh
app=.build/xcode/Build/Products/Debug/Merrylights.app/Contents/MacOS/Merrylights
$app --snapshots snapshots    # every page, every surprise, every garland
$app --film cat snapshots/cat # the frames of one surprise, 30 a second
```

A Debug build needs half a minute or more before a song starts, because the synthesizer runs without optimization. Listen in a Release build, where a carol takes half a second.

Read [AGENTS.md](AGENTS.md) for the rules and [docs/architecture/architecture.md](docs/architecture/architecture.md) for the design.
