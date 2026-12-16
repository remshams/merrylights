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
    let mainWindow = MainWindowState()
    let sprites: CharmSprites
    let season: Season

    private var overlay: OverlayController?
    private var nightShowWindows: NightShowController?
    private var screenWatch: ScreenWatch?
    private var timer: Timer?
    /// Fires when the night show may be due. Nil while it runs, starts only on request or nobody can see the screen.
    private(set) var nightShowTimer: Timer?
    private var openWindow: OpenWindowAction?
    private var opensWindowWhenReady = false

    /// `picture` loads a picture that `pictures` keeps.
    init(
        preferences: any PreferenceStorage, pictures: any CharmPictures,
        picture: @escaping @MainActor (UUID) -> CGImage?,
        songs: any SongFiles, player: any SongPlayer
    ) {
        garland = GarlandStore(preferences: preferences, pictures: pictures)
        twinkle = TwinkleStore(preferences: preferences)
        snow = SnowStore(preferences: preferences)
        jukebox = JukeboxStore(preferences: preferences, files: songs, player: player)
        surprises = SurpriseStore(preferences: preferences, now: .now, seed: .random(in: .min ... .max))
        advent = AdventStore(preferences: preferences)
        nightShow = NightShowStore(preferences: preferences, now: .now)
        sprites = CharmSprites(picture: picture)
        season = Season(garland: garland, snow: snow, surprises: surprises, nightShow: nightShow, jukebox: jukebox)
    }

    func start() {
        let look = { [unowned self] in self.look }
        overlay = OverlayController(
            garland: garland, snow: snow, surprises: surprises, season: season, sprites: sprites, look: look)
        nightShowWindows = NightShowController(store: nightShow, snow: snow, sprites: sprites, look: look)
        let screenWatch = ScreenWatch { [weak self] in self?.follow($0) }
        self.screenWatch = screenWatch
        follow(screenWatch.state)
        Task { [weak self, nightShow, surprises, garland, snow] in
            // None of this can wait for the next tick, which may be seconds away.
            let changes = Observations {
                let switches = [garland.isOn, snow.isOn, nightShow.isRunning]
                return (switches, nightShow.idleMinutes, surprises.performance?.start)
            }
            for await _ in changes { self?.update() }
        }
    }

    private func follow(_ screen: ScreenState) {
        season.screenChanged(to: screen, now: .now)
        update()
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
        let wait = season.startNightShowWhenIdle(
            now: .now, idleSeconds: Desktop.idleSeconds, isDisplayInUse: Desktop.isDisplayInUse)
        nightShowTimer = schedule(after: wait) { $0.startNightShowWhenIdle() }
    }

    private var look: GarlandLook {
        GarlandLook(
            garland: garland.garland, size: garland.size, isRetro: garland.isRetro, twinkle: twinkle.twinkle,
            notes: jukebox.soundingNotes?.map { SungNote(pitch: $0.pitch, age: $0.age) })
    }

    private func tick() {
        let surroundings = Surroundings(
            idleSeconds: Desktop.idleSeconds, pointerX: NSEvent.mouseLocation.x,
            reducesMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
        let wait = season.tick(now: .now, surroundings)
        nightShowWindows?.update()
        overlay?.update(isHidden: nightShow.isRunning || season.isPaused, isUserActive: surroundings.isUserActive)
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
