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
- `FrameRate` names two rates and holds their numbers. Everything is `smooth`, except that the overlay is `lively` while charms swing, a storm blows or a surprise plays.
- The overlay doesn't draw fewer frames to save power. At 7.5 a second, snow, lights and charms visibly jumped, and a short trail behind each flake didn't hide it.
- An overlay that nobody can see stops drawing.
- Surprises stay in a SwiftUI canvas on top, at 60 frames a second, which exists only while one plays. They need free-form paths and last seconds. The northern lights are sprites.
- macOS compiles the shader when the app starts, because Xcode's Metal toolchain is a separate download.

This replaces the canvas and the frame rates of 0003. The rest of that record still holds.

## Consequences

- Lights and snow take about 1.8% in the app and 6.7% in the window server. At 7.5 frames a second it was 0.9% and 2.8%. With both turned off, the app takes 0.1%.
- An empty see-through layer alone takes about 7.5% at 20 frames a second and 3% at 7.5, app and window server together. So only fewer frames save much more. Letting Core Animation move a few large pictures of snow costs the window server the same. So do other color spaces, and showing frames in a Core Animation transaction.
- `SpriteShader` takes the fields and the kinds of a sprite from Swift. A new kind also needs a case in the shader, which doesn't compile without it.
- The build doesn't notice a shader that doesn't compile. The tests do.
- `PerformanceTests` limits the CPU instructions of an average frame and the frames per second, for what shows for a long time. It doesn't count drawing with Metal. macOS sometimes gives the layer a new surface there, which costs about 0.9 million instructions at a random frame, and the tests failed at random because of it. So a single slow frame and a slow surprise go unnoticed. What drawing and the window server cost shows only in `scripts/measure-usage.py`.
