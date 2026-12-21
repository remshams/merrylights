# 0017: show the night show as a wallpaper

## Status

Proposed

## Date

2026-12-21

## Context

The night show starts after some idle minutes, but the user locks the Mac before that. They want to see the show on the lock screen.

macOS draws the lock screen over the wallpaper and has no public way to put anything else there. These were the choices:

- A window above the lock screen needs private calls of SkyLight. It covers Apple's lock screen and has to make way for the password field.
- A screen saver doesn't start when the user locks the Mac, only some time later.
- A wallpaper extension draws behind Apple's clock and password field, as Apple's own moving wallpapers do. It needs the private WallpaperExtensionKit.

Choosing a wallpaper that isn't a picture has no public call either. macOS keeps the choice in `Index.plist` in `~/Library/Application Support/com.apple.wallpaper/Store`, and `WallpaperAgent` reads it only when it starts.

The user's own wallpaper must come back when the app is gone.

## Decision

- The extension `MerrylightsWallpaper` draws the village. It is a still picture while the user works and plays the night show while the screen is locked.
- The app never touches the wallpaper itself. It starts its own program a second time as the `WallpaperGuard`, which saves the user's choices, swaps them, and waits for a pipe from the app to close. macOS closes the pipe however the app ends.
- The guard restores only the places that still show the night wallpaper. What the user chose in System Settings meanwhile stays.
- If the format of the choices is unknown, the guard changes nothing. If the extension doesn't start, the guard restores the choices, and the app says so and turns the switch off.
- Only one guard at a time changes the wallpaper, whichever copy of the app started it. Two at once could each take the other's village for the user's own wallpaper and save that. The lock and the saved choices are in the same folder for every copy, also for the isolated ones of the end-to-end tests.
- The app writes the user's greeting, garland, flashing and snow to a file, the `NightWallpaperLook`. The extension watches it. The sandbox lets the extension read the app's folder in Application Support and nothing else of the user's.
- The switch is off at first.
- The app reaches all this through the protocol `WallpaperKeeper`. A build without the extension has no switch.

## Consequences

- A macOS update can break the night wallpaper. The declarations in `PrivateWallpaper.h` match macOS 27.
- The App Store doesn't accept private API. A version for it has to leave out the extension target and the app's side of it: the guard and `GuardedWallpaper`. Two places in `App` name them: `Main` starts the guard and `AppDelegate` creates the keeper. Everything else goes through `WallpaperKeeper`.
- If the Mac loses power, the night wallpaper stays until the app starts again. The extension draws it without the app, so the desktop isn't empty.
- The desktop flickers for a moment when the wallpaper changes, because `WallpaperAgent` restarts.
- An end-to-end test changes the wallpaper of the Mac it runs on, kills the app and checks that the wallpaper is back. Only the running app shows that ([0012](0012-test-the-running-app-on-the-screen.md)).
- The lock screen puts its clock where the night show writes its greeting. The wallpaper writes it smaller, below the clock.
