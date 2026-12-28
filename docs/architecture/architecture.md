# Merrylights architecture

Merrylights is a macOS menu bar app with one process and no server. A see-through window on each screen shows the decorations. A local Swift package, `MerryCore`, holds the rules and the state ([ADR 0001](adr/0001-keep-the-domain-in-a-package.md)). The app target draws them with Metal ([ADR 0006](adr/0006-draw-the-decorations-with-metal.md)) and talks to macOS.

## Domain language

| Term | Meaning | Owner |
|---|---|---|
| Charm | One thing that hangs on the cable: a bulb, a snowman, a picture the user added. | `Features/Garland/Charm.swift` |
| Garland | The repeating pattern of charms for the top, bottom and sides, plus one charm for the corners. The user has one for Christmas and one for New Year, and the one of the current occasion hangs. | `Features/Garland/Garland.swift` |
| Hung charm | A charm with its place on a screen of a given size. | `Features/Garland/GarlandLayout.swift` |
| Takeover | The moment in which the garland of another occasion replaces the one that hung. It hangs dark, lights up as a whole and then starts to flash, so the flashes of both don't add up. | `Features/Season` |
| Side fade | How a side of the garland, with its corners, fades while the pointer is over it, so the whole row makes room and not only the charms near the pointer. | `Features/Garland/SideFade.swift` |
| Fade shortcut | Keys the user holds in any app, `Shortcut.defaultFade` until they record others. While they are held, every charm on every screen fades as it does under the pointer. A double tap keeps the fade until the next press, which `FadeSwitch` decides. `ShortcutFade` eases the charms out and back. | `Features/Garland/Shortcut.swift`, `Features/Garland/FadeSwitch.swift` |
| Faded opacity | How much of a charm shows while it is faded. The user sets one value for the side fade, the charms at the pointer and the fade shortcut. | `Features/Garland/GarlandStore.swift` |
| Fade preview | The time the whole garland shows the faded opacity: while the user holds its slider, and for a moment after they let go or change it. It shows the garland while the lights are off too. `ShortcutFade` eases it too. | `Features/Garland/GarlandStore.swift` |
| Twinkle | A flashing pattern and its tempo. It answers with the light signal of light *n* at time *t*. When the tempo changes, the pattern goes on from the place it has reached. | `Features/Twinkle` |
| Light signal | How bright something wants a light to be. Only the flash limit turns it into the brightness that shows. | `Features/Twinkle/FlashLimit.swift` |
| Flash limit | What each light passes through before it is drawn. It holds a light back that would flash too often, whatever drives it. | `Features/Twinkle/FlashLimit.swift` |
| Ledge | A stretch snow can settle on: a window's top edge with its round corners, or the level ground. It knows which parts of the edge show. | `Features/Snowfall/SnowLedge.swift` |
| Drift | The snow that settled on one ledge. It goes along when its window moves. | `Features/Snowfall/SnowDrift.swift` |
| Snow shelf | Where the drifts of windows on other Spaces wait. Snow piles up and melts there too, so a window has the right amount when its Space shows again. | `Features/Snowfall/SnowShelf.swift` |
| Window shake | A window that turns around quickly, again and again. Each turn knocks more snow off it. Calm snow fades instead. | `Features/Snowfall/WindowMotion.swift` |
| Sweep | A fast pointer that clears the snow on the ground. A stroke along the ground pushes a wave, a ridge that gathers snow, rolls on by itself and breaks at the side of the screen. A dive onto the ground makes a splash to both sides. Calm snow fades instead. | `Features/Snowfall/GroundSweep.swift` |
| Crumb | A bit of snow that is neither a falling flake nor part of a drift: a lump, a splinter, dust, mist, or a flake that just landed. All crumbs together are the loose snow. | `Features/Snowfall/SnowCrumb.swift` |
| Weather | How much snow falls at a moment, the wind, whether snow settles, and whether it is calm, for people who get motion sick. | `Features/Snowfall` |
| Squall | A few seconds of blizzard. Shaking the pointer starts one, unless the snow is calm or the pointer sweeps the ground. | `Features/Snowfall` |
| Carol | A song that ships with the app, as notes, for Christmas, New Year or both. A song is a carol or a MIDI file the user added. | `Features/Carols` |
| Jukebox | The playlist and its order, the instrument, and the song that plays or is paused. The carols of the occasion play by themselves and come first. The others rest until their occasion, or until the user clicks one. A song that plays when the occasion changes plays to its end. A paused song keeps its place. Going back starts the song again, or the one before it when the song has just begun. Its page is called "Music box". | `Features/Carols/JukeboxStore.swift` |
| Now playing | What macOS shows about the song: its title, its place and whether it plays. | `Features/Carols/NowPlaying.swift` |
| Score | The notes of a song with start, length and pitch. | `Features/Carols/Score.swift` |
| Listening | The lights sing along with what other apps play. A detector finds the tones that start in the sound, and a light answers each one as it does for a note of a carol. The user turns it on, and macOS then asks for the permission. | `Features/Listening` |
| Surprise | A short animated scene from a category: Christmas, German Christmas, New Year or winter. The category decides during which occasion the surprise turns up by itself. The user can ask for any surprise at any time. A performance is one run of it, with a start time, a seed, the Advent Sundays so far and a fortune. The app draws each one in a show, a file named after it such as `CatShow`, and `Surprise.show` picks the show. The user can stop a surprise with Escape, the fade shortcut or a click on a figure. The show then stands still, its figures crumble into snow and the garland gets its light back, which is its farewell. Lights in the sky and, with Reduce Motion, figures fade instead. | `Features/Surprises` |
| Fortune | What the Bleigießen, a surprise at New Year, reads from the cooled metal: a figure and its meaning. A `Deck` deals fortunes and surprises, so each one comes up once before any repeats. | `Features/Surprises/Fortune.swift` in `MerryCore` |
| Fireworks | Rockets that rise and burst in the sky, behind the snow and the garland. Each one is a picture of its age, so whoever lights them brings the timetable. The fireworks surprise has one, the long fuse lights a single rocket in the end, and in Twelve grapes three burst together at midnight. The night show has `RocketTimetable`, which works out the rockets from the time since midnight on New Year's Eve: a big show at midnight, small shows before and after it and when the night show starts, single rockets in between, and one now and then on the other days of New Year. Fireworks go by the date, so they come at New Year even when the user celebrates Christmas. Whoever chose New Year has the single rockets on every day. | `Features/Surprises/Fireworks.swift` in the app, `Features/NightShow/RocketTimetable.swift` in `MerryCore` |
| Occasion | What the app celebrates on a day: New Year from 27 December to 1 January, Christmas on every other day. The user can also choose one for every day. It decides the countdown, whether there is an advent calendar, which surprises turn up and which carols play by themselves, which garland hangs, which greeting the night show writes and which village it shows. Not to be confused with the season. | `Features/Occasion` |
| Treat | What is behind a door of the advent calendar: a fact and a gift. | `Features/Advent` |
| Dark mode effect | A decoration that dark mode can switch: the lights or the snow. The user chooses which ones follow it. | `Features/DarkMode` |
| Season | The rules between stores: input ends the night show, the show brings its music, but no carol that rests, and afterwards goes back to the song the user had paused, the media key that ends the show doesn't bring its music back, a shaken pointer starts a squall unless it is at the ground, the lights sing along with the music box before other apps, some surprises bring their own lights, the garland of another occasion hangs up at midnight, the year begins with the fireworks surprise unless the night show runs, the fade shortcut also stops a surprise, and the fade preview shows the garland while the lights are off. | `Features/Season` |
| Night show | The full-screen winter village that runs while nobody uses the Mac. It writes a greeting, and the user has one for each occasion. At New Year, rockets rise behind its village. | `Features/NightShow` |
| Village | The picture behind the night show, the header of the panel and the advent calendar. The Christmas village has the big tree and Santa's sleigh. The New Year village has the coming year in lights. The calendar always shows the Christmas village. The clock on its church shows the time of the Mac (`ChurchClock`). | `Features/NightShow` |

The "Lights" page sets the garland's place, the twinkle and listening. The owners are folders in `MerryCore/Sources/MerryCore`.

## Context

```mermaid
---
title: Merrylights and its surroundings
---
flowchart TD
    user(["User<br>works on the Mac"]):::person
    merry["Merrylights<br>Decorates the screen for Christmas and New Year"]:::system
    desktop["macOS desktop<br>windows, pointer, idle time, dark mode, hot keys"]:::external
    audio["macOS audio<br>AVAudioEngine, Core Audio"]:::external
    media["macOS Now Playing<br>MediaPlayer framework"]:::external
    login["macOS login items<br>SMAppService"]:::external
    settings[("Settings<br>UserDefaults")]:::store
    files[("Pictures and songs<br>Application Support folder")]:::store
    user -->|"chooses lights, snow and songs"| merry
    merry -->|"reads windows, input and dark mode, registers hot keys, shows overlays"| desktop
    merry -->|"plays songs, listens to other apps when the user wants it"| audio
    merry -->|"shows the song, takes play, pause, skip and seek"| media
    merry -->|"registers itself"| login
    merry -->|"loads and saves"| settings
    merry -->|"copies and reads files"| files
```

- `Desktop` reads the frames of other apps' windows through `CGWindowList`. That needs no permission. It never reads their titles or contents.
- `Desktop` observes the app's appearance, and `HolidayRuntime` passes each switch between dark and light mode to `DarkModeStore` as it happens, without polling. Idle time and the pointer still reach `Season` at each tick. With "Follow dark mode" on, dark mode turns the chosen effects on and light mode turns them off.
- `HotKey` registers keys as a Carbon hot key and reports each press and release with its time. `FadeHotKey` uses it for the fade shortcut. A press goes to `Season`, which passes it to the `FadeSwitch` in `GarlandStore` and stops a surprise. A release goes to the switch directly. When the modifier keys are up, it lets the switch end a hold whose release got lost. The hot key reports the press and the release in any app without a privacy permission ([ADR 0013](adr/0013-hold-a-carbon-hot-key-to-fade-the-garland.md)). If another app took the keys first, the "Lights" page says so.
- `SurpriseStopper` takes Escape with a `HotKey` of its own and watches for clicks, but only while a surprise plays that the user can see. The app in front doesn't get that one Escape. A click still goes to the window behind the surprise, and `NSEvent` reports it without a privacy permission ([ADR 0023](adr/0023-take-escape-only-while-a-surprise-shows.md)).
- `NowPlayingCenter` shows the song in macOS's Now Playing and passes the commands of its buttons, the media keys and headphones to `Season`, which obeys them. It takes commands only while there is a song, so the app doesn't keep the media keys from another player ([ADR 0016](adr/0016-show-the-music-box-in-now-playing.md)).
- `SpeakerPlayer` starts and stops macOS's audio engine on a queue of its own, because that takes Core Audio longer than a frame of the decorations. The main thread asks the engine for the position only while a song sounds.
- `SystemAudioTap` listens to all apps through a Core Audio tap ([ADR 0019](adr/0019-listen-to-other-apps-through-a-core-audio-tap.md)). It is the only part of the app that needs a privacy permission, so it starts only after the user turned on "Sing along with other apps". It then starts at once, so that macOS asks. Afterwards it runs only while another app plays, none uses a microphone, the Mac isn't muted and the music box is silent. The tap would hear the box, which proves nothing, and the app lets the Mac sleep while the tap runs, which would end a carol. After the first tone the lights must also be on and sing along, but they may hang behind a full-screen app. macOS shows its recording indicator while the tap runs. `AudioProcesses` asks Core Audio what the other processes do, which needs no permission. While the tap is closed, it first asks whether any output runs, and leaves the processes alone when none does. The sound stays in memory for a moment and only the tones leave the tap.
- Pictures and songs the user adds are copied to `~/Library/Application Support/Merrylights`.
- The app has no network access.

## Modules and dependencies

Arrows show the dependencies that a folder may have. [feature-dependencies.py](../../scripts/feature-dependencies.py) compares the code with [feature-dependencies.toml](../../feature-dependencies.toml) and refuses cycles between the folders of a target ([ADR 0002](adr/0002-check-the-dependencies-between-features.md)). The package boundary keeps `MerryCore` from using the app. `MerryCore` imports only Foundation, CoreGraphics and Observation, never SwiftUI or AppKit. Review enforces that, not the build.

```mermaid
---
title: The app and the MerryCore package
---
flowchart TD
    app["App<br>start, HolidayRuntime, snapshots"]:::group
    features["App features<br>Views, drawing, their own macOS adapters"]:::group
    infra["Infrastructure<br>macOS access that features share"]:::group
    shared["App shared code<br>drawing, components, design tokens"]:::group
    core["MerryCore<br>package: rules, state, protocols"]:::group
    app --> features & infra & shared & core
    features --> infra & shared & core
    infra --> shared & core
```

`HolidayRuntime` creates every store once and hands it the macOS adapters. `.holiday(runtime)` puts the stores into the SwiftUI environment. An adapter that serves one feature is in that feature's folder, and `feature-dependencies.py` refuses one in `Infrastructure`. `Infrastructure` holds only what no single feature owns: the desktop, hot keys, the settings, the app's folders in Application Support and `Isolation`, which moves the settings and folders elsewhere when the end-to-end tests launch the app with `--isolated`. `OccasionStore` answers which occasion a date has, and whoever asks passes the date. The panel and the pages ask with the time of their `TimelineView`, so they change at midnight without a timer ([ADR 0022](adr/0022-one-app-for-two-occasions.md)). There are two exceptions. A song can end when nobody is there to pass a date, so `JukeboxStore` asks a clock that `HolidayRuntime` hands it. And who changes the garland has no date to pass, so `GarlandStore` keeps the date that `Season` hands it with each tick, and the Workshop shows the occasion of that date. The stores reach macOS only through the protocols of `MerryCore`.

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
    settings["Settings<br>Settings page, dark mode, occasion"]:::group
    surprises["Surprises<br>Features/Surprises<br>Draws the short scenes, notices the user who stops one"]:::module
    snow["Snowfall<br>Features/Snowfall<br>Draws snow, snow page"]:::module
    garland["Garland<br>Features/Garland<br>Draws charms, lights page, picture files, fade hot key"]:::module
    infra["Infrastructure<br>desktop, hot keys, settings, app folders, isolation"]:::group
    menu --> main & night & garland
    main --> advent & carols & workshop & night & settings & surprises & snow & garland
    overlay --> surprises & snow & garland & infra
    advent --> night & garland
    workshop --> garland
    night --> surprises & snow & garland
    surprises --> garland
    carols & garland & surprises --> infra
```

Every feature may also use the app's `Shared` folder and `MerryCore`. `Listening` holds the tap on the sound of other apps. The diagram leaves it out, because only `App` uses it. `Settings` puts the switches of `DarkMode` and the picker of `Occasion` on one page.

```mermaid
---
title: Features of MerryCore
---
flowchart TD
    season["Season<br>Features/Season<br>Rules between the stores"]:::module
    advent["Advent<br>Features/Advent<br>Doors, facts and gifts"]:::module
    occasion["Occasion<br>Features/Occasion<br>Christmas or New Year, countdown"]:::module
    carols["Carols<br>Features/Carols<br>Scores, synthesizer, jukebox"]:::module
    listening["Listening<br>Features/Listening<br>Tones that other apps play"]:::module
    garland["Garland<br>Features/Garland<br>Charms and their layout"]:::module
    surprises["Surprises<br>Features/Surprises<br>Which scene plays when"]:::module
    snow["Snowfall<br>Features/Snowfall<br>Flakes, ledges and drifts"]:::module
    night["NightShow<br>Features/NightShow<br>When the show runs, which village it shows, where the hands of its church clock point, when rockets rise"]:::module
    dark["DarkMode<br>Features/DarkMode<br>What follows dark mode"]:::module
    twinkle["Twinkle<br>Features/Twinkle<br>What each light wants, and the flash limit"]:::module
    shared["Contracts and Shared<br>settings protocol, random numbers, Christmas Day"]:::group
    season --> carols & listening & twinkle & garland & surprises & snow & night & occasion
    listening --> carols
    advent --> carols & garland & surprises & occasion
    dark --> garland & snow
    carols & surprises & night & garland --> occasion
    carols & garland & surprises & snow & night & twinkle & occasion --> shared
```

`Season`, `Listening`, `Advent` and `DarkMode` may use `Contracts` and `Shared` too. Each store owns one settings value and saves it through `PreferenceStorage` when it changes. `MerryCore` declares what it needs from macOS as protocols:

| Protocol in `MerryCore` | What it is for | Adapter in the app | Folder |
|---|---|---|---|
| `PreferenceStorage` | Settings | `UserDefaultsPreferences` | `Infrastructure/Preferences` |
| `CharmPictures` | Pictures the user added | `CharmPictureFiles` | `Features/Garland` |
| `SongFiles` | MIDI files the user added | `SongFolder` | `Features/Carols` |
| `SongPlayer` | Playing a score | `SpeakerPlayer` | `Features/Carols` |
| `SystemAudio` | The tones that other apps play, whether they play or use a microphone, whether the Mac is muted, and when the user has answered the question for the permission | `SystemAudioTap` | `Features/Listening` |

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
        Note over Season: may start a surprise or a squall,<br>end the night show or hang the other garland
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
2. `Season` answers each tick with the time of the next one. It is soon while the user is active or a surprise plays, and late when the user is away. `OverlayController` stops the drawing when there is nothing to see. When macOS reports that an overlay became visible or got covered, its drawing starts or stops at once, without waiting for a tick. It asks for the windows once for all screens, only now and then, and only while somebody sees an overlay. An overlay that shows again gets their places before its first frame. It also asks when a new surprise starts, so an Escape right after the start stops it.
3. `FrameRate` holds the frame rates, and `FrameClock` turns the time between frames into a step. A `SpriteView` draws only while macOS reports its window as visible, so a page behind another app's window costs nothing. When it can be seen again, the first frame comes at once. Each frame copies the stores into a `Decorations` value. The night show draws the same way with `NightShowScene`, and `NightShowController` raises its rate while a rocket rises or bursts.
4. Snow on a moving window needs the window's place in every frame. `OverlayController` asks for it only while a mouse button is down, a window with snow on it moves or the user switches to another Space. Only the moving window, the switch, a sweep and a surprise that crumbles raise the rate, to `FrameRate.following` ([ADR 0014](adr/0014-follow-a-moving-window-in-every-frame.md), [0015](adr/0015-sweep-the-ground-with-a-fast-pointer.md)).
5. While a surprise plays, a SwiftUI canvas on top draws it at the full rate of a common screen. SwiftUI goes on with a canvas that nobody sees, so `OverlayController` removes it while the overlay is hidden and makes a new one when it shows again. The surprise follows the clock, so it goes on at the right place. The northern lights and the fireworks are sprites and need no canvas. The long fuse and the dud use both, with their sparks as sprites behind the garland. `SurpriseShow.frameRate` says how often the overlay draws meanwhile.
6. When the user stops a surprise, `ScreenScene` breaks its figures into a `Crumble` once. It reads the drawn pixels back, so a show needs no code for it. The flakes are sprites and fall at `FrameRate.following`.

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
        Overlay->>Jukebox: soundingNotes, through Season
        Jukebox->>Player: position
        Player-->>Jukebox: seconds into the song
        Jukebox-->>Overlay: notes and their age
    end
    Player-->>Jukebox: the song ended, play the next
```

`CarolBook` writes the carols as text notation and `MidiFile` reads the user's files. Both become a `Score`. The lights read the player's position every frame, which keeps "Sing along" in time ([ADR 0004](adr/0004-synthesize-the-music.md)). A paused song keeps its samples, so it goes on at once. `NowPlayingCenter` hears about each change and macOS moves the progress bar by itself in between. When a file is missing or broken, the page says why and the playlist goes on with the next song.

### Singing along with other apps

1. The user turns on the switch on the "Lights" page. `ListeningStore` starts `SystemAudioTap` at the next tick, and macOS asks for the permission. Core Audio blocks its caller meanwhile, so the tap has a queue of its own. After the answer, macOS activates the last app with a Dock icon, so `HolidayRuntime` puts the main window in front again.
2. `ToneDetector` measures how loud each of the 12 tones is and reports the ones that start. `ListeningStore` drops repeats that come faster than `ToneLights.shortestRepeat`. When the lights start to follow something else, the music box, another app or nothing, or the music box starts its song at another place, `Season` lets them rest for `Season.settling`. This keeps the handover calm. The rule that no light flashes too fast ([ADR 0005](adr/0005-never-flash-faster-than-twice-a-second.md)) has one owner, `FlashLimit`. `GarlandScene` sends every light through it, after the pattern, the notes, the takeover, the surprise and the fades. It limits the light of a charm, not how see-through the fades make its picture. The app gets a `LightSignal` from `Twinkle` and can't read a brightness from it, so nobody draws a new pattern or a new source of music without the limit by accident.
3. While the music box is silent, and the lights need the tones or no tone was heard yet, `ListeningStore` asks every `ListeningStore.checkInterval` whether another app plays or uses a microphone, and whether the Mac is muted. While the tap is closed and no output of the Mac runs, nothing plays, so the answer comes without asking about each app. It stops the tap as soon as a check finds a microphone or a muted Mac, and after `ListeningStore.patience` without an app that plays.
4. `Season` hands the lights the notes of the music box, or else those of other apps. After `ListeningStore.patience` without a tone, the lights twinkle again.
5. macOS reports no error without the permission, only silence. So `ListeningStore` saves the switch after the first tone, together with the identity that macOS gave the permission to. After an update that macOS takes for another app, the switch is off, and no question comes at launch.

## Tests and quality gates

Git hooks from [lefthook.yml](../../lefthook.yml) run the quick checks at each commit and [check.sh](../../scripts/check.sh) at each push ([ADR 0008](adr/0008-check-every-push-with-git-hooks.md)). [pre-push.py](../../scripts/pre-push.py) records a commit that passed in the clone's git folder. [mac-checks.py](../../scripts/mac-checks.py) reports it to GitHub as the commit status that a merge into `main` needs, and runs `check.sh` first for a commit without a record ([ADR 0021](adr/0021-report-the-checks-from-a-mac-of-our-own.md)). GitHub runs `check.sh` only when somebody starts [checks.yml](../../.github/workflows/checks.yml). It runs the end-to-end tests and all mutation tests on `main` when a T3 task starts them every night ([nightly.yml](../../.github/workflows/nightly.yml), [ADR 0020](adr/0020-run-the-slow-tests-on-github-at-night.md)).

- `swift format`, SwiftLint and the folder dependencies. The folder check also refuses a type in `Infrastructure` that serves one feature.
- [unused-code.py](../../scripts/unused-code.py) refuses a declaration that no production code uses. [doc-references.py](../../scripts/doc-references.py) refuses a name or link in this document, `AGENTS.md`, the README, the [user guide](../guide.md), the [development guide](../development.md) or the ADR index that points at code or a file that is gone ([ADR 0011](adr/0011-check-what-agents-leave-behind.md)). It also refuses a count of what the code lists, such as the number of charms, and, in this document and `AGENTS.md`, a duration, rate, size or percentage as a number. Name the constant there. [architecture-page.py](../../scripts/architecture-page.py) refuses an `architecture.html` that is older than this document. It needs the `architecture-docs` skill on the Mac that runs it.
- `MerryCoreTests` test the rules without a screen. Each test sits in the folder of the sources it covers. Rules that must hold for every input also run on seeded random inputs ([ADR 0009](adr/0009-check-rules-with-seeded-random-inputs.md)). [core-coverage.py](../../scripts/core-coverage.py) runs them and fails when they leave too many lines of `MerryCore` unused.
- `MerrylightsTests` run in the app. They limit the CPU instructions that the app's own code needs for an average frame of what shows for a long time: the garland, the garland with snow, the same with snow on windows, and the night show. Surprises and other short changes have no limit, and neither does a single slow frame. A virtual Mac doesn't count instructions, so GitHub skips these limits. The tests also limit the number of frames, check that the overlay slows down again after a surprise, a squall, a moved window or a swept ground, check that surprises show something and don't flicker the lights, that each one goes away when the user stops it and a click counts only on its figures, count how often the light of the fireworks, and of the sparks of the long fuse and the dud, flares up in the whole sky and in its parts, and fail when the sprite shader doesn't compile. Others check how the app puts the parts together: that each setting reaches what the overlay draws, how a point turns into the overlay's coordinates, and what a drag in the Workshop carries and where it lands. The overlay reads the pointer, the mouse button, the windows and Reduce Motion through the `DesktopReader` that `HolidayRuntime` gets, so the tests hand in their own and nobody who works on the Mac changes a result.
- [mutation-tests.py](../../scripts/mutation-tests.py) runs every night on the whole package, and by hand on the changed sources and on the sources whose tests changed ([ADR 0010](adr/0010-mutate-the-sources-whose-tests-changed.md)). Muter breaks `MerryCore` in small ways, and a mutant that no test notices fails the run ([ADR 0007](adr/0007-test-the-tests-with-mutants.md)).
- `MerrylightsUITests` launch the DebugEndToEnd build configuration, a copy of Debug in which the app has the bundle identifier `dev.remshams.merrylights.e2e`, and click through it on the real screen with XCUITest. They check that starting the app leaves the focus where it was, that the panel and every page have their controls, that the garland shows on the screen and a click on a charm reaches the window behind it, that Escape and a click stop a surprise and only the first Escape is taken, and that the app keeps its settings and shows its window only at the first launch. They don't check what the settings do, which `MerryCoreTests` cover. [e2e-tests.py](../../scripts/e2e-tests.py) runs them. Each launch starts as a new user with `--isolated` and chooses the occasion, so the tests find the same pages on every day of the year, and the script deletes the tested build's settings and files afterwards. The installed app's settings stay untouched.
- [measure-usage.py](../../scripts/measure-usage.py) measures by hand what the tests can't see: drawing with Metal, the work of Metal's threads and macOS's window server.
- Several checkouts and projects share the Mac's screen. `e2e-tests.py`, [install-macos-app.py](../../scripts/install-macos-app.py) and `measure-usage.py` take turns through the lock in [screen.py](../../scripts/screen.py), which Time Tracker's UI tests also take. Before its tests, `e2e-tests.py` waits until no other copy of the app is on the screen and quits the installed one, which it starts again afterwards.

[AGENTS.md](../../AGENTS.md) holds the rules for agents. `check.sh` keeps it short.

## Decisions

The [ADR index](adr/README.md) lists the decisions behind this design.
