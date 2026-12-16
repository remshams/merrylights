import AppKit
import MerryCore
import SwiftUI

/// Creates the stores and the windows, and keeps the season moving.
final class HolidayRuntime {
    /// Often enough to follow a dragged window and to recognize a shaken pointer.
    private static let beat = 1.0 / 15
    /// Often enough to notice that the user is back.
    private static let restingBeat = 1.0 / 4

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
    private var timer: Timer?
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
        let timer = Timer(timeInterval: Self.beat, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = Self.beat / 4
        self.timer = timer
        // Common modes keep the decorations alive while a menu is open.
        RunLoop.main.add(timer, forMode: .common)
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
        season.tick(now: .now, surroundings, isDisplayInUse: Desktop.isDisplayInUse)
        nightShowWindows?.update()
        let isUserActive = surroundings.idleSeconds < 1
        overlay?.update(isHidden: nightShow.isRunning, isUserActive: isUserActive)
        let isBusy = isUserActive || surprises.performance != nil
        timer?.fireDate = .now.addingTimeInterval(isBusy ? Self.beat : Self.restingBeat)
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
