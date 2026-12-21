import AppKit
import MerryCore
import Observation
import SwiftUI

/// Creates the stores and the windows, and keeps the season moving.
final class HolidayRuntime {
    let garland: GarlandStore
    let twinkle: TwinkleStore
    let snow: SnowStore
    let jukebox: JukeboxStore
    let surprises: SurpriseStore
    let advent: AdventStore
    let nightShow: NightShowStore
    let nightWallpaper: NightWallpaperStore
    let darkMode: DarkModeStore
    let mainWindow = MainWindowState()
    let sprites: CharmSprites
    let season: Season

    private let fadeHotKey = FadeHotKey()
    private let nowPlaying = NowPlayingCenter()
    private var overlay: OverlayController?
    private var nightShowWindows: NightShowController?
    private var timer: Timer?
    private var appearance: NSKeyValueObservation?
    /// Fires when the night show may be due. Nil while it runs or starts only on request.
    private(set) var nightShowTimer: Timer?
    private var openWindow: OpenWindowAction?
    private var opensWindowWhenReady = false

    /// `picture` loads a picture that `pictures` keeps. Without a `wallpaper`, the app has no night wallpaper.
    init(
        preferences: any PreferenceStorage, pictures: any CharmPictures,
        picture: @escaping @MainActor (UUID) -> CGImage?,
        songs: any SongFiles, player: any SongPlayer, wallpaper: (any WallpaperKeeper)? = nil
    ) {
        garland = GarlandStore(preferences: preferences, pictures: pictures)
        twinkle = TwinkleStore(preferences: preferences)
        snow = SnowStore(preferences: preferences)
        jukebox = JukeboxStore(preferences: preferences, files: songs, player: player, seed: .random(in: .min ... .max))
        surprises = SurpriseStore(preferences: preferences, now: .now, seed: .random(in: .min ... .max))
        advent = AdventStore(preferences: preferences)
        nightShow = NightShowStore(preferences: preferences, now: .now)
        nightWallpaper = NightWallpaperStore(preferences: preferences, keeper: wallpaper)
        darkMode = DarkModeStore(preferences: preferences, garland: garland, snow: snow)
        sprites = CharmSprites(picture: picture)
        season = Season(garland: garland, snow: snow, surprises: surprises, nightShow: nightShow, jukebox: jukebox)
    }

    func start() {
        overlay = makeOverlay()
        nightShowWindows = NightShowController(store: nightShow, snow: snow, sprites: sprites, look: lookNow)
        fadeHotKey.start(garland)
        nowPlaying.start(jukebox) { [season] in season.obey($0, now: .now) }
        nightWallpaper.start()
        appearance = Desktop.observeDarkMode { [darkMode] in darkMode.noticeAppearance(isDark: $0) }
        update()
        Task { [weak self, nightShow, surprises, garland, snow] in
            // None of this can wait for the next tick, which may be seconds away.
            let changes = Observations {
                let switches = [
                    garland.isOn, garland.isPreviewingFade(at: FadeClock.now), snow.isOn, nightShow.isRunning,
                ]
                return (switches, nightShow.idleMinutes, surprises.performance?.start)
            }
            for await _ in changes { self?.update() }
        }
        Task { [weak self, nightWallpaper] in
            for await look in Observations({ [weak self] in nightWallpaper.isOn ? self?.nightWallpaperLook : nil }) {
                if let look { nightWallpaper.wear(look) }
            }
        }
    }

    private func update() {
        tick()
        startNightShowWhenIdle()
    }

    /// Runs `action` once, or never without a time. Common modes keep the decorations alive while a menu is open.
    private func schedule(after seconds: Double?, _ action: @escaping @MainActor @Sendable (HolidayRuntime) -> Void)
        -> Timer?
    {
        guard let seconds else { return nil }
        let timer = Timer(timeInterval: seconds, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { if let self { action(self) } }
        }
        timer.tolerance = min(1, seconds / 4)
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }

    private func startNightShowWhenIdle() {
        nightShowTimer?.invalidate()
        let wait = nightShow.startWhenIdle(
            now: .now, idleSeconds: Desktop.idleSeconds, isDisplayInUse: Desktop.isDisplayInUse)
        nightShowTimer = schedule(after: wait) { $0.startNightShowWhenIdle() }
    }

    /// The overlay, without windows until its first update.
    func makeOverlay() -> OverlayController {
        OverlayController(
            garland: garland, snow: snow, surprises: surprises, season: season, sprites: sprites, look: lookNow)
    }

    /// Reads the look of the garland when a frame asks for it.
    private var lookNow: () -> GarlandLook { { [unowned self] in self.look } }

    private var look: GarlandLook {
        fadeHotKey.noticeModifiers()
        return GarlandLook(
            garland: garland.garland, size: garland.size, isRetro: garland.isRetro, twinkle: twinkle.twinkle,
            notes: jukebox.soundingNotes?.map { SungNote(pitch: $0.pitch, age: $0.age) },
            isFaded: garland.isFaded(at: FadeClock.now), fadedOpacity: garland.fadedOpacity
        )
    }

    private var nightWallpaperLook: NightWallpaperLook {
        NightWallpaperLook(
            greeting: nightShow.greeting, garland: garland.garland, charmSize: garland.size, isRetro: garland.isRetro,
            twinkle: twinkle.twinkle, isSnowCalm: snow.isCalm)
    }

    private func tick() {
        let surroundings = Surroundings(
            idleSeconds: Desktop.idleSeconds, pointerX: NSEvent.mouseLocation.x,
            isPointerAtGround: Desktop.isPointerAtGround,
            reducesMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
        let wait = season.tick(now: .now, surroundings)
        nightShowWindows?.update()
        overlay?.update(isHidden: nightShow.isRunning)
        timer?.invalidate()
        timer = schedule(after: wait) { $0.tick() }
    }

    // MARK: Main window

    /// SwiftUI hands `openWindow` only to scene content, so the menu bar icon passes it here.
    func install(_ openWindow: OpenWindowAction) {
        self.openWindow = openWindow
        if opensWindowWhenReady {
            opensWindowWhenReady = false
            showWindow()
        }
    }

    func showWindow(on page: MainPage? = nil) {
        if let page { mainWindow.page = page }
        guard let openWindow else {
            opensWindowWhenReady = true
            return
        }
        openWindow(id: MerrylightsApp.mainWindow)
        NSApplication.shared.activate()
    }
}
