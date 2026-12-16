# 0003: draw everything in one canvas per screen

## Status

Partly replaced by [0006](0006-draw-the-decorations-with-metal.md)

## Date

2026-12-16

## Context

A screen can hold 70 charms, several hundred snowflakes and a running surprise. The 1995 app used one tiny window per icon. One SwiftUI view per charm or flake would make SwiftUI compare hundreds of views in every frame. SpriteKit would handle the load, but it brings its own scene tree and is hard to render to a picture in a test.

## Decision

- Each screen gets one see-through window that ignores the mouse, with one SwiftUI `Canvas`.
- A scene has two steps. `advance` moves its state to a point in time. `draw` only paints.
- Charms are painted once and kept as images.
- Surprises are functions of the elapsed time and a seed. They keep no state between frames.
- Debug builds render the same scenes to PNG files with `--snapshots` and `--film`.

## Consequences

- The same time and seed give the same picture, so a scene can be reviewed without a screen.
- Nothing in the overlay can receive a click. Anything the user operates belongs in the app's windows.
- The canvas redraws the whole screen each frame. The frame rate stays at 30 outside surprises to keep the cost down.
