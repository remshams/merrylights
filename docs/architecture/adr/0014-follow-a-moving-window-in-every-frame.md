# 0014: follow a moving window in every frame

## Status

Proposed

## Date

2026-12-19

## Context

Snow on a window used to fall off as soon as the window moved, and it jumped when the Dock changed its size. It should go along with the window instead, and come off when the user shakes the window.

- macOS doesn't announce when another app's window moves. The overlay has to ask for the list of windows, and did so at most every 0.05 seconds. Snow that moves this seldom visibly jumps behind its window.
- [0006](0006-draw-the-decorations-with-metal.md) draws the overlay as seldom as it can, because the window server pays for each frame. At that rate the snow trails behind a window too.
- A frame shows a moment after macOS reported the window's place. On a video of the screen, the snow was about 12 milliseconds late even at 60 frames a second.

## Decision

- While a window with snow on it moves, the overlay draws at `FrameRate.following` and asks for the windows in every frame. It slows down again shortly after the last step, as `WindowMotion` defines it.
- While a mouse button is down, it also asks in every frame, at the rate it has. So it notices the start of a drag without a faster rate for every click.
- `WindowMotion` predicts how far the window gets until the frame shows. It also counts how often the window turns around, which is how the app recognizes a shake.
- A window that jumps, for example to half of the screen, keeps its snow. So does one that is dragged to its place. Only a shake or closing the window brings the snow down.
- macOS lists only the windows of the current Space, so a closed window and one on another Space look the same. `NSWorkspace.activeSpaceDidChangeNotification` tells them apart. The snow of windows that leave right after it waits on the `SnowShelf` until they are back. Nothing tracks those windows meanwhile. `SnowShelf` only counts how much snow fell and melted since they left.
- A window that goes to full screen leaves the list about half a second before the notification. A picture of it that fills the screen takes its place, so that counts as a switch too. So does a window that slides off the side of the screen and leaves before it comes to rest, as `WindowMotion` defines it. A window that rests there is on a neighbouring screen.
- Without a switch, the snow falls when one window leaves. When several leave at once, the user hid an app or quit it, and their snow is just gone. A minimized or hidden window comes back bare.
- The overlay looks for windows equally often whether the user is active or only reads. Otherwise it would miss the half second in which a Space slides away, and the snow would hang in the air.
- Each tab of a window is a window of its own to macOS. A window that appears in the place of one that left takes over its snow.
- `LooseSnow` limits how much snow is in the air at once, because each crumb costs time to draw.
- Calm snow fades from a shaken window. Nothing flies around, because it is for people who get motion sick.

This adds a third rate to the two of 0006. The rest of that record still holds.

## Consequences

- Measured on an M6 Mac mini with a 1920 by 1080 screen, in percent of one core. "Before" is the app without this change. Each number is the average of two runs, which differed by up to 5 points for the shake and 1.5 for the rest. The window server needs about 37% to drag the window without Merrylights.

  | | App before | App after | Window server before | Window server after |
  |---|---|---|---|---|
  | Nothing moves | 1.8 | 1.9 | 7.0 | 7.9 |
  | A window is dragged | 3.1 | 7.4 | 37.4 | 39.2 |
  | A window is shaken | 11.9 | 12.9 | 40.7 | 40.5 |

- With several screens, each one asks for the list of windows itself while a mouse button is down. The measurements are from one screen.
- Each screen has its own snow. A window that moves to another screen arrives there without any.
- macOS never says that a window on another Space closed. Its snow stays on the shelf until newer snow needs the room.
- A window that closes right after a switch loses its snow without a fall.
- Snow stands still while the overlay draws nothing, for example behind a full-screen app. That includes the snow on the shelf. Until it draws again, a window that closes counts as one on another Space.
- The shelf doesn't know which windows cover others, so snow piles up on all of them.
- The prediction is wrong for a moment when a window stops or turns around. On the video the snow was then up to 6 points off.
- `PerformanceTests` fails when the overlay stays at the high rate after a window was dragged or shaken. It limits the cost of a frame with snow on windows that stand still, not while one moves.
