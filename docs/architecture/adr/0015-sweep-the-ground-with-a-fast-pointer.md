# 0015: sweep the ground with a fast pointer

## Status

Proposed

## Date

2026-12-20

## Context

Snow piles up on the ground until it covers the feet of the figures there. The user wants to clear it with the pointer: a fast dive to the bottom of the screen or a fast stroke from side to side. We filmed five designs, and the user chose the one where the pointer pushes a wave of snow.

- The overlay lets every click through and gets no mouse events. It only reads where the pointer is, once per frame.
- The overlay ends above the Dock, so the ground does too. The pointer is often below it.
- A shaken pointer already starts a blizzard, and a sweep back and forth looks the same to `PointerShake`.
- [0014](0014-follow-a-moving-window-in-every-frame.md) lets only a moving window raise the frame rate.

## Decision

- `GroundSweep` compares the pointer's places in two frames and treats the way between them as a stroke. So it misses nothing at `FrameRate.smooth`, however fast the pointer is.
- A stroke sweeps within `GroundSweep.reach` of the ground and anywhere below it, which includes the Dock. Reaching for the Dock must not sweep, so a stroke and a dive need a speed that a pointer rarely has there. `GroundSweep.slowestStroke` and `GroundSweep.slowestDive` are estimates. We didn't measure how people reach for the Dock.
- A longer frame follows a break, for example a sleeping display. Nobody saw where the pointer went, so it doesn't sweep. Neither does a pointer that comes from another screen, or one that stands still while the Dock or the resolution changes.
- While swept snow moves, the overlay draws at `FrameRate.following`. A pointer that finds no snow changes nothing about the rate.
- The wave isn't part of the drift. `Snowfall.shownDrifts` adds it for drawing, so the ridge can't leave snow behind.
- At the ground, a shaken pointer doesn't start a blizzard, as long as snow settles.
- Calm snow fades where the pointer sweeps. Nothing flies around.

## Consequences

- Somebody who moves very fast across the Dock or down to it clears the snow without wanting to. It comes back by itself.
- Snow that leaves the ground doesn't settle there again, but it can land on a window.
- A shake at the bottom of the screen starts no blizzard even if the ground is bare.
- Each screen sweeps its own ground. A wave ends at the side of its screen.
- Measured on an M6 Mac mini with a 1920 by 1080 screen, one run each, in percent of one core. "Before" is the app without this change. The pointer sweeps back and forth once in two seconds. The overlay is back at its rate at rest within two seconds.

  | | App before | App after | Window server before | Window server after |
  |---|---|---|---|---|
  | Nothing moves | 1.8 | 1.8 | 4.4 | 4.3 |
  | The pointer sweeps | 4.7 | 6.6 | 13.9 | 17.2 |

- `PerformanceTests` fails when the overlay stays at the high rate after a stroke or a dive. It doesn't limit the cost of a frame during one.
