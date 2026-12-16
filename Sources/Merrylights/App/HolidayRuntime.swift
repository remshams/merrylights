import AppKit
import MerryCore
import SwiftUI

/// Creates the stores and the windows, and keeps the season moving.
final class HolidayRuntime {
    /// Often enough to follow a dragged window and to recognize a shaken pointer.
    private static let beat = 1.0 / 15

    let garland: GarlandStore
    let twinkle: TwinkleStore
    let snow: SnowStore
    let jukebox: JukeboxStore
    let surprises: SurpriseStore
    let advent: AdventStore
    let nightShow: NightShowStore
    let mainWindow = MainWindowState()
    let sprites: CharmSprites

    private var overlay: OverlayController?
    private var nightShowWindows: NightShowController?
    private var timer: Timer?
    private var shake = PointerShake()
    private var showStartedMusic = false
    private var openWindow: OpenWindowAction?
    private var opensWindowWhenReady = false

    init(preferences: any PreferenceStorage, pictures: CharmPictureFiles, songs: any SongFiles, player: any SongPlayer)
    {
        garland = GarlandStore(preferences: preferences, pictures: pictures)
        twinkle = TwinkleStore(preferences: preferences)
        snow = SnowStore(preferences: preferences)
        jukebox = JukeboxStore(preferences: preferences, files: songs, player: player)
        surprises = SurpriseStore(preferences: preferences, now: .now, seed: .random(in: .min ... .max))
        advent = AdventStore(preferences: preferences)
        nightShow = NightShowStore(preferences: preferences, now: .now)
        sprites = CharmSprites(picture: pictures.picture)
    }

    func start() {
        let look = { [unowned self] in self.look }
        overlay = OverlayController(garland: garland, snow: snow, surprises: surprises, sprites: sprites, look: look)
        nightShowWindows = NightShowController(store: nightShow, sprites: sprites, look: look)
        let timer = Timer(timeInterval: Self.beat, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = Self.beat / 4
        // Common modes keep the decorations alive while a menu is open.
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private var look: GarlandLook {
        GarlandLook(
            garland: garland.garland, size: garland.size, isRetro: garland.isRetro, twinkle: twinkle.twinkle,
            notes: jukebox.soundingNotes?.map { note in
                SungNote(pitch: note.pitch, age: max(0, (jukebox.position ?? 0) - note.start))
            })
    }

    private func tick() {
        let now = Date.now
        let idle = Desktop.idleSeconds
        if nightShow.isRunning {
            if idle < 0.3 { nightShow.noticeInput(now: now) }
        } else {
            nightShow.tick(now: now, idleSeconds: idle, isDisplayInUse: Desktop.isDisplayInUse)
            let reducesMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            surprises.tick(now: now, isQuiet: !garland.isOn || reducesMotion)
            if snow.isOn, shake.move(to: NSEvent.mouseLocation.x, at: now.timeIntervalSinceReferenceDate) {
                snow.startSquall()
            }
        }
        playNightMusic()
        nightShowWindows?.update()
        overlay?.update(isHidden: nightShow.isRunning)
    }

    /// Music that the show started ends with the show. Music the user started goes on.
    private func playNightMusic() {
        if nightShow.isRunning, jukebox.playsInNightShow, !jukebox.isPlaying, !showStartedMusic {
            jukebox.start()
            showStartedMusic = true
        } else if !nightShow.isRunning, showStartedMusic {
            jukebox.stop()
            showStartedMusic = false
        }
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
