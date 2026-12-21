# Merrylights architecture

Merrylights is a macOS menu bar app without a server. It has two helper processes for the night wallpaper ([ADR 0017](adr/0017-show-the-night-show-as-a-wallpaper.md)). A see-through window on each screen shows the decorations. A local Swift package, `MerryCore`, holds the rules and the state ([ADR 0001](adr/0001-keep-the-domain-in-a-package.md)). The app target draws them with Metal ([ADR 0006](adr/0006-draw-the-decorations-with-metal.md)) and talks to macOS.

## Domain language

| Term | Meaning | Owner |
|---|---|---|
| Charm | One thing that hangs on the cable: a bulb, a snowman, a picture the user added. | `Features/Garland/Charm.swift` |
| Garland | The repeating pattern of charms for the top, bottom and sides, plus one charm for the corners. | `Features/Garland/Garland.swift` |
| Hung charm | A charm with its place on a screen of a given size. | `Features/Garland/GarlandLayout.swift` |
| Side fade | How a side of the garland, with its corners, fades while the pointer is over it, so the whole row makes room and not only the charms near the pointer. | `Features/Garland/SideFade.swift` |
| Fade shortcut | Keys the user holds in any app, `Shortcut.defaultFade` until they record others. While they are held, every charm on every screen fades as it does under the pointer. A double tap keeps the fade until the next press, which `FadeSwitch` decides. `ShortcutFade` eases the charms out and back. | `Features/Garland/Shortcut.swift`, `Features/Garland/FadeSwitch.swift` |
| Faded opacity | How much of a charm shows while it is faded. The user sets one value for the side fade, the charms at the pointer and the fade shortcut. | `Features/Garland/GarlandStore.swift` |
| Fade preview | The time the whole garland shows the faded opacity: while the user holds its slider, and for a moment after they let go or change it. It shows the garland while the lights are off too. `ShortcutFade` eases it too. | `Features/Garland/GarlandStore.swift` |
| Twinkle | A flashing pattern and its tempo. It answers how bright light *n* is at time *t*. | `Features/Twinkle` |
| Ledge | A level stretch snow can settle on: a window's top edge, or the ground. It knows which parts of the edge show. | `Features/Snowfall/SnowLedge.swift` |
| Drift | The snow that settled on one ledge. It goes along when its window moves. | `Features/Snowfall/SnowDrift.swift` |
| Snow shelf | Where the drifts of windows on other Spaces wait. Snow piles up and melts there too, so a window has the right amount when its Space shows again. | `Features/Snowfall/SnowShelf.swift` |
| Window shake | A window that turns around quickly, again and again. Each turn knocks more snow off it. Calm snow fades instead. | `Features/Snowfall/WindowMotion.swift` |
| Sweep | A fast pointer that clears the snow on the ground. A stroke along the ground pushes a wave, a ridge that gathers snow, rolls on by itself and breaks at the side of the screen. A dive onto the ground makes a splash to both sides. Calm snow fades instead. | `Features/Snowfall/GroundSweep.swift` |
| Crumb | A bit of snow that is neither a falling flake nor part of a drift: a lump, a splinter, dust, mist, or a flake that just landed. All crumbs together are the loose snow. | `Features/Snowfall/SnowCrumb.swift` |
| Weather | How much snow falls at a moment, the wind, whether snow settles, and whether it is calm, for people who get motion sick. | `Features/Snowfall` |
| Squall | A few seconds of blizzard. Shaking the pointer starts one, unless the snow is calm or the pointer sweeps the ground. | `Features/Snowfall` |
| Carol | A song that ships with the app, as notes. A song is a carol or a MIDI file the user added. | `Features/Carols` |
| Jukebox | The playlist and its order, the instrument, and the song that plays or is paused. A paused song keeps its place. Going back starts the song again, or the one before it when the song has just begun. Its page is called "Music box". | `Features/Carols/JukeboxStore.swift` |
| Now playing | What macOS shows about the song: its title, its place and whether it plays. | `Features/Carols/NowPlaying.swift` |
| Score | The notes of a song with start, length and pitch. | `Features/Carols/Score.swift` |
| Surprise | A short animated scene from a tradition: classic, German Christmas or wild. A performance is one run of it, with a start time, a seed and the Advent Sundays so far. The app draws each one in a show, a file named after it such as `CatShow`, and `Surprise.show` picks the show. | `Features/Surprises` |
| Treat | What is behind a door of the advent calendar: a fact and a gift. | `Features/Advent` |
| Dark mode effect | A decoration that dark mode can switch: the lights or the snow. The user chooses which ones follow it. | `Features/DarkMode` |
| Season | The rules between stores: input ends the night show, the show brings its music and afterwards goes back to the song the user had paused, the media key that ends the show doesn't bring its music back, a shaken pointer starts a squall unless it is at the ground, some surprises bring their own lights, and the fade preview shows the garland while the lights are off. | `Features/Season` |
| Night show | The full-screen winter village that runs while nobody uses the Mac. | `Features/NightShow` |
| Night wallpaper | The village as the desktop picture. It stands still until the user locks the screen, and then the night show plays. | `Features/NightWallpaper` |
| Night wallpaper look | The user's greeting, garland, flashing and snow, as the night wallpaper shows them. | `Features/NightWallpaper/NightWallpaperLook.swift` |
| Wallpaper choices | Which wallpaper macOS shows on each space and display. The app changes them for the night wallpaper and puts the user's own back. | `Features/NightWallpaper/WallpaperChoices.swift` |

The "Lights" page sets both the garland's place and the twinkle. The owners are folders in `MerryCore/Sources/MerryCore`.

## Context

```mermaid
---
title: Merrylights and its surroundings
---
flowchart TD
    user(["User<br>works on the Mac"]):::person
    merry["Merrylights<br>Decorates the screen for Christmas"]:::system
    desktop["macOS desktop<br>windows, pointer, idle time, dark mode, hot keys"]:::external
    audio["macOS audio<br>AVAudioEngine"]:::external
    media["macOS Now Playing<br>MediaPlayer framework"]:::external
    login["macOS login items<br>SMAppService"]:::external
    wallpaper["macOS wallpaper<br>WallpaperAgent, private"]:::external
    settings[("Settings<br>UserDefaults")]:::store
    files[("Pictures and songs<br>Application Support folder")]:::store
    user -->|"chooses lights, snow and songs"| merry
    merry -->|"reads windows, input and dark mode, registers a hot key, shows overlays"| desktop
    merry -->|"plays songs"| audio
    merry -->|"shows the song, takes play, pause, skip and seek"| media
    merry -->|"registers itself"| login
    merry -->|"swaps and draws the wallpaper"| wallpaper
    merry -->|"loads and saves"| settings
    merry -->|"copies and reads files"| files
```

- `Desktop` reads the frames of other apps' windows through `CGWindowList`. That needs no permission. It never reads their titles or contents.
- `Desktop` observes the app's appearance, and `HolidayRuntime` passes each switch between dark and light mode to `DarkModeStore` as it happens, without polling. Idle time and the pointer still reach `Season` at each tick. With "Follow dark mode" on, dark mode turns the chosen effects on and light mode turns them off.
- `FadeHotKey` registers the fade shortcut as a Carbon hot key and passes each press and release, with its time, to the `FadeSwitch` in `GarlandStore`. When the modifier keys are up, it lets the switch end a hold whose release got lost. The hot key reports the press and the release in any app without a privacy permission ([ADR 0013](adr/0013-hold-a-carbon-hot-key-to-fade-the-garland.md)). If another app took the keys first, the "Lights" page says so.
- `NowPlayingCenter` shows the song in macOS's Now Playing and passes the commands of its buttons, the media keys and headphones to `Season`, which obeys them. It takes commands only while there is a song, so the app doesn't keep the media keys from another player ([ADR 0016](adr/0016-show-the-music-box-in-now-playing.md)).
- Pictures and songs the user adds are copied to `~/Library/Application Support/Merrylights`.
- The app has no network access.

## Processes

```mermaid
---
title: The app and its helpers
---
flowchart TD
    app["Merrylights<br>menu bar app<br>Decorations, windows, settings"]:::process
    guard["WallpaperGuard<br>the same program, started by the app<br>Swaps the wallpaper and restores it"]:::process
    extension["MerrylightsWallpaper<br>sandboxed app extension<br>Draws the night wallpaper"]:::process
    agent["WallpaperAgent<br>macOS, private"]:::external
    choices[("Wallpaper choices<br>property list of macOS")]:::store
    look[("Look of the night wallpaper<br>Application Support folder")]:::store
    app -->|"writes"| look
    extension -->|"reads"| look
    extension -->|"signals that it shows"| guard
    app -->|"starts it, and ends it by closing a pipe"| guard
    guard -->|"writes and restores"| choices
    guard -->|"restarts"| agent
    agent -->|"reads"| choices
    agent -->|"asks for layers, tells when the screen locks"| extension
```

- The guard runs only while the night wallpaper is on, and at launch when an earlier one couldn't finish. macOS may start the extension at other times, for example to ask what it offers. It then does nothing.
- macOS closes the pipe when the app ends in any way. So the user's wallpaper comes back after a crash and a force quit too. After a power cut it comes back when the app starts again.
- The app writes the user's greeting, garland, flashing and snow to a file, and the extension watches it (`NightWallpaperFiles`). The sandbox lets the extension read only the app's folder in Application Support.
- All copies of the app share one lock, so only one of them changes the wallpaper at a time.

## Modules and dependencies

Arrows show the dependencies that a folder may have. [feature-dependencies.py](../../scripts/feature-dependencies.py) compares the code with [feature-dependencies.toml](../../feature-dependencies.toml) and refuses cycles between the folders of a target ([ADR 0002](adr/0002-check-the-dependencies-between-features.md)). The package boundary keeps `MerryCore` from using the app. `MerryCore` imports only Foundation, CoreGraphics and Observation, never SwiftUI or AppKit. Review enforces that, not the build.

```mermaid
---
title: The app and the MerryCore package
---
flowchart TD
    app["App<br>start, HolidayRuntime, snapshots"]:::group
    features["App features<br>12 folders: views, drawing, their own macOS adapters"]:::group
    infra["Infrastructure<br>4 folders: macOS access that features share"]:::group
    shared["App shared code<br>drawing, components, design tokens"]:::group
    core["MerryCore<br>package: rules, state, protocols"]:::group
    extension["MerrylightsWallpaper<br>app extension: the night wallpaper"]:::group
    extension --> features & shared & core
    app --> features & infra & shared & core
    features --> infra & shared & core
    infra --> shared & core
```

`Sources/MerrylightsWallpaper` is a target of its own. It compiles the files that draw the night show a second time. The Xcode project lists them, and a new drawing file that the night show needs must join that list. The build fails without it.

`HolidayRuntime` creates every store once and hands it the macOS adapters. `.holiday(runtime)` puts the stores into the SwiftUI environment. An adapter that serves one feature is in that feature's folder, and `feature-dependencies.py` refuses one in `Infrastructure`. `Infrastructure` holds only what no single feature owns: the desktop, the settings, the app's folders in Application Support and `Isolation`, which moves the settings and folders elsewhere when the end-to-end tests launch the app with `--isolated`. The stores reach macOS only through the protocols of `MerryCore`.

```mermaid
---
title: Features of the app
---
flowchart TD
    menu["MenuBar<br>Features/MenuBar<br>Menu bar panel"]:::module
    main["MainWindow<br>Features/MainWindow<br>Window with one page per topic, login item"]:::module
    overlay["Overlay<br>Features/Overlay<br>Decorations on every screen"]:::module
    advent["Advent<br>Features/Advent<br>Calendar page"]:::module
    carols["Carols<br>Features/Carols<br>Music box page, song files, player, Now Playing"]:::module
    workshop["Workshop<br>Features/Workshop<br>Garland editor"]:::module
    night["NightShow<br>Features/NightShow<br>Full-screen winter village"]:::module
    wallpaper["NightWallpaper<br>Features/NightWallpaper<br>Switch, wallpaper guard"]:::module
    dark["DarkMode<br>Features/DarkMode<br>Settings page"]:::module
    surprises["Surprises<br>Features/Surprises<br>Draws the short scenes"]:::module
    snow["Snowfall<br>Features/Snowfall<br>Draws snow, snow page"]:::module
    garland["Garland<br>Features/Garland<br>Draws charms, lights page, picture files, fade hot key"]:::module
    menu --> main & night & wallpaper & garland
    main --> advent & carols & workshop & night & dark & surprises & snow & garland
    overlay --> surprises & snow & garland
    advent --> night & garland
    workshop --> garland
    night --> wallpaper & surprises & snow & garland
    surprises --> garland
```

Every feature may also use the app's `Shared` folder and `MerryCore`. `Overlay`, `Carols`, `Garland` and `NightWallpaper` use `Infrastructure` too.

```mermaid
---
title: Features of MerryCore
---
flowchart TD
    season["Season<br>Features/Season<br>Rules between the stores"]:::module
    advent["Advent<br>Features/Advent<br>Doors, facts and gifts"]:::module
    carols["Carols<br>Features/Carols<br>Scores, synthesizer, jukebox"]:::module
    garland["Garland<br>Features/Garland<br>Charms and their layout"]:::module
    surprises["Surprises<br>Features/Surprises<br>Which scene plays when"]:::module
    snow["Snowfall<br>Features/Snowfall<br>Flakes, ledges and drifts"]:::module
    night["NightShow<br>Features/NightShow<br>When the show runs"]:::module
    wallpaper["NightWallpaper<br>Features/NightWallpaper<br>Whose wallpaper shows where"]:::module
    dark["DarkMode<br>Features/DarkMode<br>What follows dark mode"]:::module
    twinkle["Twinkle<br>Features/Twinkle<br>Brightness of each light"]:::module
    shared["Contracts and Shared<br>settings protocol, random numbers, Christmas Day"]:::group
    season --> carols & garland & surprises & snow & night
    advent --> carols & garland & surprises
    dark --> garland & snow
    wallpaper --> garland & night & twinkle
    carols & garland & surprises & snow & night & wallpaper & twinkle --> shared
```

`Season`, `Advent` and `DarkMode` may use `Contracts` and `Shared` too. Each store owns one settings value and saves it through `PreferenceStorage` when it changes. `MerryCore` declares what it needs from macOS as protocols:

| Protocol in `MerryCore` | What it is for | Adapter in the app | Folder |
|---|---|---|---|
| `PreferenceStorage` | Settings | `UserDefaultsPreferences` | `Infrastructure/Preferences` |
| `CharmPictures` | Pictures the user added | `CharmPictureFiles` | `Features/Garland` |
| `SongFiles` | MIDI files the user added | `SongFolder` | `Features/Carols` |
| `SongPlayer` | Playing a score | `SpeakerPlayer` | `Features/Carols` |
| `WallpaperKeeper` | Showing the night wallpaper and restoring the user's | `GuardedWallpaper` | `Features/NightWallpaper` |
| `WallpaperSystem` | The single steps of that, in the guard | `MacWallpaper` | `Features/NightWallpaper` |

`AppDelegate` passes no `WallpaperKeeper` when the app doesn't contain the extension. The night wallpaper then has no switch.

## Runtime flow

### Drawing the decorations

```mermaid
---
title: From a tick to a frame on the screen
---
sequenceDiagram
    participant Runtime as HolidayRuntime
    participant Season as Season
    participant Overlay as OverlayController
    participant View as SpriteView
    participant Scene as ScreenScene
    participant Renderer as SpriteRenderer
    loop as often as Season asks
        Runtime->>Season: tick(idle time, pointer)
        Note over Season: may start a surprise or a squall<br>or end the night show
        Season-->>Runtime: seconds until the next tick
        Runtime->>Overlay: update
        Overlay->>Scene: setLedges(windows)
        Overlay->>View: frame rate, or nil to stop
    end
    loop every frame
        opt a window with snow moves, the Space changes<br>or a mouse button is down
            View->>Scene: setLedges(windows)
        end
        View->>Scene: advance(decorations)
        View->>Scene: sprites
        Scene-->>View: sprite batches
        View->>Renderer: draw
    end
```

1. `OverlayController` keeps one click-through window per screen, the size of the area inside the menu bar and the Dock.
2. `Season` answers each tick with the time of the next one. It is soon while the user is active or a surprise plays, and late when the user is away. `OverlayController` stops the drawing when there is nothing to see. It asks for the windows once for all screens, and then only now and then.
3. `FrameRate` holds the frame rates, and `FrameClock` turns the time between frames into a step. Each frame copies the stores into a `Decorations` value. The night show draws the same way with `NightShowScene`.
4. Snow on a moving window needs the window's place in every frame. `OverlayController` asks for it only while a mouse button is down, a window with snow on it moves or the user switches to another Space. Only the moving window, the switch and a sweep raise the rate, to `FrameRate.following` ([ADR 0014](adr/0014-follow-a-moving-window-in-every-frame.md), [0015](adr/0015-sweep-the-ground-with-a-fast-pointer.md)).
5. While a surprise plays, a SwiftUI canvas on top draws it at the full rate of a common screen. The northern lights are sprites and need no canvas.

`CharmArt` paints charms with paths. `CharmSprites` renders each one to an image once, and `GarlandScene` collects the images it needs on a `SpriteSheet`.

### Starting and ending the night show

```mermaid
---
title: From an idle Mac to the night show and back
---
sequenceDiagram
    participant Runtime as HolidayRuntime
    participant Season as Season
    participant Store as NightShowStore
    participant Windows as NightShowController
    Runtime->>Store: startWhenIdle(idle time)
    Store-->>Runtime: seconds until the next check
    Note over Runtime: one timer waits that long
    Runtime->>Store: startWhenIdle(idle time), now it is due
    Store-->>Runtime: isRunning changed
    Runtime->>Windows: update, opens the panels
    Runtime->>Season: tick(idle time), lower than before
    Season->>Store: noticeInput
    Store-->>Runtime: isRunning changed
    Runtime->>Windows: update, closes the panels
```

1. A tick sees input when the idle time is lower than at the tick before. The panel also ends the show when it gets a key or a click.
2. `NightShowController` asks for the keyboard at every tick until a panel has it. The app in front stays in front.
3. While an app keeps the display awake, the store checks again after a fixed wait.

### Playing a song

```mermaid
---
title: From the play button to lights that sing along
---
sequenceDiagram
    actor User as User
    participant Jukebox as JukeboxStore
    participant Files as SongFolder
    participant Player as SpeakerPlayer
    participant Synth as MusicBox
    participant Media as NowPlayingCenter
    participant Overlay as OverlayController
    User->>Jukebox: play(song)
    opt a file the user added
        Jukebox->>Files: data(named)
        Files-->>Jukebox: MIDI data
    end
    Jukebox->>Player: play(score, instrument)
    Player->>Synth: play(score), in the background
    Synth-->>Player: samples
    Player-->>Jukebox: the first tone sounds
    Jukebox-->>Media: nowPlaying changed
    loop every frame
        Overlay->>Jukebox: soundingNotes
        Jukebox->>Player: position
        Player-->>Jukebox: seconds into the song
        Jukebox-->>Overlay: notes and their age
    end
    Player-->>Jukebox: the song ended, play the next
```

`CarolBook` writes the carols as text notation and `MidiFile` reads the user's files. Both become a `Score`. The lights read the player's position every frame, which keeps "Sing along" in time ([ADR 0004](adr/0004-synthesize-the-music.md)). A paused song keeps its samples, so it goes on at once. `NowPlayingCenter` hears about each change and macOS moves the progress bar by itself in between. When a file is missing or broken, the page says why and the playlist goes on with the next song.

## Tests and quality gates

[check.sh](../../scripts/check.sh) runs on the developer's Mac. There is no CI. Git hooks from [lefthook.yml](../../lefthook.yml) run the quick checks at each commit. Each push runs `check.sh`, then the mutation tests of the changed `MerryCore` sources and of the sources whose tests changed, then the end-to-end tests ([ADR 0008](adr/0008-check-every-push-with-git-hooks.md), [ADR 0010](adr/0010-mutate-the-sources-whose-tests-changed.md), [ADR 0012](adr/0012-test-the-running-app-on-the-screen.md)).

- `swift format`, SwiftLint and the folder dependencies. The folder check also refuses a type in `Infrastructure` that serves one feature.
- [unused-code.py](../../scripts/unused-code.py) refuses a declaration that no production code uses. [doc-references.py](../../scripts/doc-references.py) refuses a name or link in this document, `AGENTS.md`, the README or the ADR index that points at code or a file that is gone ([ADR 0011](adr/0011-check-what-agents-leave-behind.md)).
- `MerryCoreTests` test the rules without a screen. Each test sits in the folder of the sources it covers. Rules that must hold for every input also run on seeded random inputs ([ADR 0009](adr/0009-check-rules-with-seeded-random-inputs.md)). [core-coverage.py](../../scripts/core-coverage.py) runs them and fails when they leave too many lines of `MerryCore` unused.
- `MerrylightsTests` run in the app. They limit the CPU instructions that the average and the worst frame cost on the thread that draws them, for the calm overlay, every surprise, a squall, a window that is dragged, shaken or closed, a ground that is swept, a changed garland and the night show. A surprise's first second has a limit of its own. The tests also limit the number of frames, check that the overlay slows down again after a window moved or the pointer swept the ground, check that surprises don't flicker the lights and fail when the sprite shader doesn't compile. Others check how the app puts the parts together: that each setting reaches what the overlay draws, how a point turns into the overlay's coordinates, and what a drag in the Workshop carries and where it lands.
- [mutation-tests.py](../../scripts/mutation-tests.py) runs at each push on the changed sources and on the sources whose tests changed, and by hand on the whole package. Muter breaks `MerryCore` in small ways, and a mutant that no test notices fails the run ([ADR 0007](adr/0007-test-the-tests-with-mutants.md)).
- `MerrylightsUITests` launch the DebugEndToEnd build configuration, a copy of Debug in which the app has the bundle identifier `dev.remshams.merrylights.e2e`, and click through it on the real screen with XCUITest. They check that starting the app leaves the focus where it was, that the panel and every page have their controls, that the garland shows on the screen and a click on a charm reaches the window behind it, and that the app keeps its settings and shows its window only at the first launch. They also turn on the night wallpaper, crash and quit the app and check that the Mac's own wallpaper is back. They don't check what the settings do, which `MerryCoreTests` cover. [e2e-tests.py](../../scripts/e2e-tests.py) runs them. Each launch starts as a new user with `--isolated`, and the script deletes the tested build's settings and files afterwards. The installed app's settings stay untouched. The wallpaper of the Mac does change during the test, so the script waits until each `WallpaperGuard` has put it back.
- [measure-usage.py](../../scripts/measure-usage.py) measures by hand what the tests can't see: the work of Metal's threads and macOS's window server.
- Several checkouts share the Mac's screen. `e2e-tests.py`, [install-macos-app.py](../../scripts/install-macos-app.py) and `measure-usage.py` take turns through the lock in [screen.py](../../scripts/screen.py). Before its tests, `e2e-tests.py` waits until no other copy of the app is on the screen and quits the installed one, which it starts again afterwards.

[AGENTS.md](../../AGENTS.md) lists each rule with what enforces it.

## Decisions

The [ADR index](adr/README.md) lists the decisions behind this design.
