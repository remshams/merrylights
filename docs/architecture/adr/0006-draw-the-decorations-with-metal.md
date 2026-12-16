# 0006: draw the decorations with Metal

## Status

Proposed

## Date

2026-12-16

## Context

With one SwiftUI `Canvas` per screen ([0003](0003-draw-everything-in-one-canvas-per-screen.md)), lights and snow took 8% of a CPU core in the app and 7% in macOS's window server. The app is on all day, so that is too much.

Measurements on an M6 Mac mini with a 1920 by 1080 screen showed what costs time:

- The canvas turns every flake and cable into paths again in each frame.
- The window server needs about 0.2% of a core for each frame per second, even when only a few pixels change.
- Two views that draw at 15 and 20 frames a second make it put the screen together 35 times.
- One Core Animation layer per charm and flake moves the work to the window server. At 30 frames a second it cost 16%, more than the canvas.

## Decision

- A scene's second step returns `SpriteBatch` values, plain lists of small pictures. `SpriteRenderer` draws each batch with one Metal call into one surface per view.
- `FrameRate` names three rates and holds their numbers. The overlay is `calm` while snow falls and lights fade slowly, `smooth` while music plays or the lights flash fast, and `lively` while charms swing, a storm blows or a surprise plays. The night show and the pictures in the windows, which the user looks at, are `smooth`.
- Each flake draws a short trail of its motion, as a film camera does, because the calm rate looks like jumps without it.
- An overlay that nobody can see stops drawing.
- Surprises stay in a SwiftUI canvas on top, at 60 frames a second, which exists only while one plays. They need free-form paths and last seconds. The northern lights are sprites.
- macOS compiles the shader when the app starts, because Xcode's Metal toolchain is a separate download.

This replaces the canvas and the frame rates of 0003. The rest of that record still holds.

## Consequences

- Lights and snow take about 0.9% in the app and 2.5% in the window server. With both turned off, the app takes 0.1%.
- An empty see-through layer alone takes 7.2% at 20 frames a second, 3.9% at 10 and 2.4% at 6, app and window server together. Its resolution and window level make no difference. So only fewer frames save much more, and 2% would mean about five a second.
- `SpriteShader` takes the fields and the kinds of a sprite from Swift. A new kind also needs a case in the shader, which doesn't compile without it.
- The build doesn't notice a shader that doesn't compile. The tests do.
- `PerformanceTests` limits the CPU instructions of a frame and the frames per second. What the window server pays shows only in `scripts/measure-usage.py`.
