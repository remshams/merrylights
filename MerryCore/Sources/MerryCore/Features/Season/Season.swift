import CoreGraphics
import Foundation

/// What the Mac reports at every tick.
public struct Surroundings: Equatable, Sendable {
    public var idleSeconds: Double
    public var pointerX: CGFloat
    /// True where a fast pointer sweeps the snow on the ground.
    public var isPointerAtGround: Bool
    public var reducesMotion: Bool

    public init(idleSeconds: Double, pointerX: CGFloat, isPointerAtGround: Bool, reducesMotion: Bool) {
        self.idleSeconds = idleSeconds
        self.pointerX = pointerX
        self.isPointerAtGround = isPointerAtGround
        self.reducesMotion = reducesMotion
    }

    /// True while the user moves the pointer or types.
    public var isUserActive: Bool { idleSeconds < 1 }
}

/// Lets the stores act on each other: what the user does starts blizzards and ends the night show, and the night show
/// brings its music.
@MainActor
public final class Season {
    /// Seconds between two ticks, often enough to recognize a shaken pointer.
    static let beat = 1.0 / 15
    /// Often enough to notice a user who starts to move again, and the one who ends the night show.
    static let restingBeat = 1.0 / 4
    /// Enough for somebody who isn't there.
    static let awayBeat = 3.0
    /// The user is away after this many seconds without input. Somebody who only reads may shake the pointer at any
    /// moment, and that needs a quick answer.
    static let awayAfter = 120.0
    /// A media key that ends the night show reaches the music box within this many seconds.
    static let mediaKeyDelay = 1.0

    private let garland: GarlandStore
    private let snow: SnowStore
    private let surprises: SurpriseStore
    private let nightShow: NightShowStore
    private let jukebox: JukeboxStore
    private var shake = PointerShake()
    private var wasGarlandOn: Bool
    private var showStartedMusic = false
    /// The user had paused a song when the show started the music.
    private var showResumedSong = false
    private var showMusicEnd = Date.distantPast
    private var lastIdleSeconds = 0.0

    public init(
        garland: GarlandStore, snow: SnowStore, surprises: SurpriseStore, nightShow: NightShowStore,
        jukebox: JukeboxStore
    ) {
        self.garland = garland
        self.snow = snow
        self.surprises = surprises
        self.nightShow = nightShow
        self.jukebox = jukebox
        wasGarlandOn = garland.isOn
    }

    /// What hangs on the screen now, or nil. A surprise that plays with the lights brings a string of its own when the
    /// lights are off or the top side is bare. The fade preview shows the user's garland while the lights are off.
    /// `time` is on the clock of `GarlandStore.setFadedOpacity`.
    public func shownGarland(at time: Double) -> Garland? {
        if surprises.performance?.surprise.needsGarland == true {
            if !garland.isOn || garland.garland.pattern(on: .top).isEmpty { return GarlandPreset.classic.garland }
        }
        return garland.isOn || garland.isPreviewingFade(at: time) ? garland.garland : nil
    }

    /// Moves everything on. Returns the seconds until the next tick.
    public func tick(now: Date, _ surroundings: Surroundings) -> Double {
        // The idle time only falls when there was input.
        let hadInput = surroundings.idleSeconds < lastIdleSeconds
        lastIdleSeconds = surroundings.idleSeconds
        if nightShow.isRunning {
            if hadInput { nightShow.noticeInput(now: now) }
        } else {
            surprises.tick(now: now, isQuiet: !garland.isOn || surroundings.reducesMotion)
            if snow.isOn, shake.move(to: surroundings.pointerX, at: now.timeIntervalSinceReferenceDate) {
                // Down there, the user sweeps the snow instead.
                if !(snow.settles && surroundings.isPointerAtGround) { snow.startSquall() }
            }
        }
        // Turning the lights off means now, not after the show.
        if wasGarlandOn, !garland.isOn, surprises.performance?.surprise.needsGarland == true { surprises.stop() }
        wasGarlandOn = garland.isOn
        playNightMusic(now: now)
        // A surprise stands still behind the night show.
        if nightShow.isRunning { return Self.restingBeat }
        if surroundings.isUserActive || surprises.performance != nil { return Self.beat }
        return surroundings.idleSeconds < Self.awayAfter ? Self.restingBeat : Self.awayBeat
    }

    /// Whether a media key may make the music box sound. The key that ended the show would otherwise bring its music
    /// back, because the music has already ended when macOS passes the key on.
    public func letsMediaKeyPlay(now: Date) -> Bool {
        jukebox.isPlaying || now.timeIntervalSince(showMusicEnd) >= Self.mediaKeyDelay
    }

    /// Music that the show started ends with the show. Music the user started goes on.
    private func playNightMusic(now: Date) {
        if nightShow.isRunning, jukebox.playsInNightShow, !jukebox.isPlaying, !showStartedMusic {
            showResumedSong = jukebox.current != nil
            jukebox.start()
            showStartedMusic = true
        } else if !nightShow.isRunning, showStartedMusic {
            // A song the user had paused before the show waits for them again.
            if showResumedSong { jukebox.pause() } else { jukebox.stop() }
            showStartedMusic = false
            showMusicEnd = now
        }
    }
}
