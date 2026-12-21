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

The user's own wallpaper must come back when they turn the night off or quit the app. After a crash it's enough that it comes back when the app starts again.

## Decision

- The extension `MerrylightsWallpaper` draws the village. It is a still picture while the user works and plays the night show while the screen is locked.
- The app swaps the wallpaper itself, on a queue of its own (`SwappedWallpaper`). It saves the user's choices first. Quitting blocks the app until they are back, which takes a second, or a few when macOS writes its old choices back. `kill` counts as quitting.
- A second process could bring the wallpaper back after a crash too. A first version had one. It was dropped, because the next launch does the same, and the user found that good enough.
- Only the places that still show the night wallpaper are restored. What the user chose in System Settings meanwhile stays. The switch stays on, so the village covers the new wallpaper at the next launch, and quitting brings the new one back.
- `WallpaperSwap` in `MerryCore` holds the steps of the swap, and `MacWallpaper` in the app does them. So the tests can let any step fail or cut the swap off there. The choices are saved before anything changes. They are deleted only after `WallpaperAgent` has restarted with them, because it can otherwise save the village over the restored file. At every launch the app looks for saved choices and finishes what an earlier one didn't.
- If the format of the choices is unknown, the app changes nothing. The extension sends a Darwin notification when macOS asks it for a picture. Without it, the app restores the choices, says so and turns the switch off. That the extension runs proves nothing, because macOS starts it for other reasons too.
- System Settings doesn't list the night wallpaper. The format it wants for that is private and changed with macOS 27.3, and the switch is enough.
- Only one copy of the app at a time changes the wallpaper (`WallpaperSwap`). In a second one, the switch goes off and says why. Two at once could each take the other's village for the user's own wallpaper and save that. Every copy shares the lock and the saved choices, also the isolated ones of the end-to-end tests. Each build has its own extension, but their identifiers start alike (`WallpaperChoices.nights`), so any copy can finish what another left behind.
- The app writes the user's greeting, garland, flashing and snow to a file, the `NightWallpaperLook`. The extension watches it. The sandbox lets the extension read the app's folder in Application Support and nothing else of the user's.
- The switch is off at first.
- The app reaches all this through the protocol `WallpaperKeeper`. A build without the extension has no switch.

## Consequences

- A macOS update can break the night wallpaper. The declarations in `PrivateWallpaper.h` match macOS 27.
- The App Store doesn't accept private API. A version for it has to leave out the extension target and the app's side of it: the files next to `NightWallpaperSwitch`. Only `AppDelegate` names them, where it creates the keeper. Everything else goes through `WallpaperKeeper`.
- If the app crashes, is force-quit or the Mac loses power, the night wallpaper stays until the app starts again. The extension draws it without the app, so the desktop isn't empty.
- The desktop flickers for a moment when the wallpaper changes, because `WallpaperAgent` restarts.
- An end-to-end test changes the wallpaper of the Mac it runs on, crashes and quits the app and checks when the wallpaper is back. Only the running app shows that ([0012](0012-test-the-running-app-on-the-screen.md)).
- The lock screen puts its clock where the night show writes its greeting. The wallpaper writes it smaller, below the clock.
