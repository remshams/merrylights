# Merrylights architecture

Merrylights is a macOS menu bar app with one process and no server. A see-through window on each screen shows the decorations. A local Swift package, `MerryCore`, holds the rules and the state. The app target draws them and talks to macOS.

## Domain language

| Term | Meaning | Owner |
|---|---|---|
| Charm | One thing that hangs on the cable: a bulb, a snowman, a picture the user added. | `Features/Garland/Charm.swift` |
| Garland | The repeating pattern of charms for the top, bottom and sides, plus one charm for the corners. | `Features/Garland/Garland.swift` |
| Hung charm | A charm with its place on a screen of a given size. | `Features/Garland/GarlandLayout.swift` |
| Twinkle | A flashing pattern and its tempo. It answers how bright light *n* is at time *t*. | `Features/Twinkle` |
| Ledge | A level stretch snow can settle on: the visible part of a window's top edge, or the ground. | `Features/Snowfall/SnowLedge.swift` |
| Drift | The snow that settled on one ledge. | `Features/Snowfall/SnowLedge.swift` |
| Weather | How much snow falls at a moment, the wind, and whether snow settles. | `Features/Snowfall` |
| Squall | A few seconds of blizzard. Shaking the pointer starts one. | `Features/Snowfall` |
| Carol | A song that ships with the app, as notes. A song is a carol or a MIDI file the user added. | `Features/Carols` |
| Jukebox | The playlist, the instrument and the song that plays now. Its page is called "Music box". | `Features/Carols/JukeboxStore.swift` |
| Score | The notes of a song with start, length and pitch. | `Features/Carols/Score.swift` |
| Surprise | A short animated scene. A performance is one run of it, with a start time and a seed. The app draws each one in a file named after it, such as `CatShow`. | `Features/Surprises` |
| Treat | What is behind a door of the advent calendar: a fact and a gift. | `Features/Advent` |
| Season | The rules between stores: input ends the night show, the show brings its music, a shaken pointer starts a squall, some surprises bring their own lights. | `Features/Season` |
| Night show | The full-screen winter village that runs while nobody uses the Mac. | `Features/NightShow` |

The "Lights" page sets both the garland's place and the twinkle. The owners are folders in `MerryCore/Sources/MerryCore`.

## The two targets

```mermaid
flowchart LR
    subgraph app["Merrylights (app)"]
        App --> Windows["Features: pages, menu bar"]
        App --> Overlay["Features: overlay, night show"]
        App --> Infra["Infrastructure: audio, desktop, files, login, preferences"]
    end
    subgraph core["MerryCore (package)"]
        Stores["Stores"] --> Rules["Rules and layout"]
        Stores --> Ports["Protocols"]
    end
    Windows --> Stores
    Overlay --> Stores
    Infra -. implements .-> Ports
```

- `MerryCore` can import Foundation, CoreGraphics types and Observation, never SwiftUI or AppKit ([ADR 0001](adr/0001-keep-the-domain-in-a-package.md)).
- `HolidayRuntime` in the app creates every store once and hands it the macOS adapters. `.holiday(runtime)` puts the stores into the SwiftUI environment.
- [feature-dependencies.toml](../../feature-dependencies.toml) lists which folder uses which ([ADR 0002](adr/0002-check-the-dependencies-between-features.md)).

Each store owns one settings value and saves it through `PreferenceStorage` when it changes.

| Protocol in `MerryCore` | What it is for | Adapter in the app |
|---|---|---|
| `PreferenceStorage` | Settings | `UserDefaultsPreferences` |
| `CharmPictures` | Pictures the user added | `CharmPictureFiles` |
| `SongFiles` | MIDI files the user added | `SongFolder` |
| `SongPlayer` | Playing a score | `SpeakerPlayer` |

## How a frame is drawn

1. `OverlayController` keeps one click-through window per screen, the size of the area inside the menu bar and the Dock.
2. `HolidayRuntime` ticks several times a second, less often while nobody touches the Mac. It passes idle time and the pointer to `Season`, which starts surprises and the night show. Then `OverlayController` looks up where the windows are, and stops drawing when there is nothing to see. It asks for the windows often only while the user drags something.
3. The overlay's `SpriteView` draws as seldom as the motion allows (`FrameRate`), and `FrameClock` turns the time between frames into a step. Each frame copies the stores into a `Decorations` value, calls `ScreenScene.advance` and then `ScreenScene.sprites`, and draws the sprites with Metal. The night show does the same with `NightShowScene` ([ADR 0006](adr/0006-draw-the-decorations-with-metal.md)).
4. While a surprise plays, a SwiftUI canvas on top draws it at the full rate of a common screen.

`CharmArt` paints charms with paths. `CharmSprites` renders each one to an image once, and `GarlandScene` collects the images it needs on a `SpriteSheet`.

## Music

`CarolBook` writes the carols as text notation and `MidiFile` reads the user's files. Both become a `Score`. `MusicBox` turns a score into samples away from the main actor, and `SpeakerPlayer` plays them. The lights read the player's position every frame, which keeps "Sing along" in time ([ADR 0004](adr/0004-synthesize-the-music.md)).

## What the app touches

- It reads the frames of other apps' windows through `CGWindowList`. That needs no permission. It never reads their titles or contents.
- Settings are in the app's `UserDefaults`. Pictures and songs the user adds are copied to `~/Library/Application Support/Merrylights`.
- "Open at login" registers the app through `SMAppService`.
- It has no network access.

## Decisions

See the [ADR index](adr/README.md).
