import AppKit
import MerryCore
import Observation
import SwiftUI

/// Creates the stores and the windows, and keeps the season moving.
final class HolidayRuntime {
    let occasions: OccasionStore
    let garland: GarlandStore
    let twinkle: TwinkleStore
    let snow: SnowStore
    let jukebox: JukeboxStore
    let listening: ListeningStore
    let surprises: SurpriseStore
    let advent: AdventStore
    let nightShow: NightShowStore
    let darkMode: DarkModeStore
    let mainWindow = MainWindowState()
    let sprites: CharmSprites
    let season: Season

    private let desktop: DesktopReader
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

    /// `picture` loads a picture that `pictures` keeps.
    init(
        preferences: any PreferenceStorage, pictures: any CharmPictures,
        picture: @escaping @MainActor (UUID) -> CGImage?,
        songs: any SongFiles, player: any SongPlayer, audio: any SystemAudio, desktop: DesktopReader
    ) {
        self.desktop = desktop
        occasions = OccasionStore(preferences: preferences)
        garland = GarlandStore(preferences: preferences, pictures: pictures, occasions: occasions, now: .now)
        twinkle = TwinkleStore(preferences: preferences)
        snow = SnowStore(preferences: preferences)
        jukebox = JukeboxStore(
            preferences: preferences, files: songs, player: player, occasions: occasions,
            seed: .random(in: .min ... .max), now: { .now })
        listening = ListeningStore(preferences: preferences, audio: audio)
        surprises = SurpriseStore(
            preferences: preferences, occasions: occasions, now: .now, seed: .random(in: .min ... .max))
        advent = AdventStore(preferences: preferences, occasions: occasions)
        nightShow = NightShowStore(preferences: preferences, occasions: occasions, now: .now)
        darkMode = DarkModeStore(preferences: preferences, garland: garland, snow: snow)
        sprites = CharmSprites(picture: picture)
        season = Season(
            garland: garland, snow: snow, surprises: surprises, nightShow: nightShow, jukebox: jukebox,
            twinkle: twinkle, listening: listening)
    }

    func start() {
        overlay = makeOverlay()
        nightShowWindows = NightShowController(store: nightShow, snow: snow, sprites: sprites, look: lookNow)
        fadeHotKey.start(garland) { [season] in season.pressFadeShortcut(at: $0, now: .now) }
        listening.onAnswer = { [weak self] in self?.bringWindowBack() }
        nowPlaying.start(jukebox) { [season] in season.obey($0, now: .now) }
        appearance = Desktop.observeDarkMode { [darkMode] in darkMode.noticeAppearance(isDark: $0) }
        update()
        Task { [weak self, nightShow, surprises, garland, snow, season, listening] in
            // None of this can wait for the next tick, which may be seconds away.
            let changes = Observations {
                let switches = [
                    garland.isOn, garland.isPreviewingFade(at: UptimeClock.now), snow.isOn, nightShow.isRunning,
                    season.needsOtherApps, listening.isOn, surprises.canStop,
                ]
                return (switches, nightShow.idleMinutes, surprises.performance?.start)
            }
            for await _ in changes { self?.update() }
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
            garland: garland, snow: snow, surprises: surprises, season: season, sprites: sprites,
            desktop: desktop, look: lookNow)
    }

    /// Reads the look of the garland when a frame asks for it.
    private var lookNow: () -> GarlandLook { { [unowned self] in self.look } }

    private var look: GarlandLook {
        fadeHotKey.noticeModifiers()
        return GarlandLook(
            garland: garland.garland, size: garland.size, isRetro: garland.isRetro, twinkle: twinkle.twinkle,
            notes: season.soundingNotes(at: UptimeClock.now)?.map { SungNote(pitch: $0.pitch, age: $0.age) },
            takeover: season.takeover(at: UptimeClock.now),
            isFaded: garland.isFaded(at: UptimeClock.now), fadedOpacity: garland.fadedOpacity
        )
    }

    private func tick() {
        let pointer = desktop.pointer()
        let surroundings = Surroundings(
            idleSeconds: Desktop.idleSeconds, pointerX: pointer.x, isPointerAtGround: Desktop.isAtGround(pointer),
            reducesMotion: desktop.reducesMotion())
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

    /// Puts the window in front again after macOS asked for a permission. When the question closes, macOS activates the
    /// last app with a Dock icon, and the window would vanish behind that app's windows. A window that the user closed
    /// meanwhile stays closed.
    private func bringWindowBack() {
        let app = NSApplication.shared
        guard let window = app.windows.first(where: { $0.identifier?.rawValue == MerrylightsApp.mainWindow })
        else { return }
        Task {
            // macOS sometimes refuses while the other app is still coming to the front, and doesn't say when that ends.
            for _ in 1...10 where !app.isActive && window.isVisible {
                // It always refuses `activate` alone, because the user is in the other app by now.
                window.orderFrontRegardless()
                app.activate()
                try? await Task.sleep(for: .seconds(0.1))
            }
        }
    }
}
