import CoreGraphics
import Foundation

/// What the Mac reports at every tick.
public struct Surroundings: Equatable, Sendable {
    public var idleSeconds: Double
    public var pointerX: CGFloat
    public var reducesMotion: Bool

    public init(idleSeconds: Double, pointerX: CGFloat, reducesMotion: Bool) {
        self.idleSeconds = idleSeconds
        self.pointerX = pointerX
        self.reducesMotion = reducesMotion
    }

    /// True while the user moves the pointer or types.
    public var isUserActive: Bool { idleSeconds < 1 }
}

/// Whether anybody can see the screen. macOS announces when it changes.
public struct ScreenState: Equatable, Sendable {
    public var isLocked: Bool
    public var isAsleep: Bool

    public init(isLocked: Bool, isAsleep: Bool) {
        self.isLocked = isLocked
        self.isAsleep = isAsleep
    }

    public var isHidden: Bool { isLocked || isAsleep }
}

/// Lets the stores act on each other: what the user does starts blizzards and ends the night show, and the night show
/// brings its music.
@MainActor
public final class Season {
    /// Seconds between two ticks, often enough to follow a dragged window and to recognize a shaken pointer.
    static let beat = 1.0 / 15
    /// Often enough to notice a user who starts to move again, and the one who ends the night show.
    static let restingBeat = 1.0 / 4
    /// Enough for somebody who isn't there.
    static let awayBeat = 3.0
    /// The user is away after this many seconds without input. Somebody who only reads may shake the pointer or drag a
    /// window at any moment, and both need a quick answer.
    static let awayAfter = 120.0

    private let garland: GarlandStore
    private let snow: SnowStore
    private let surprises: SurpriseStore
    private let nightShow: NightShowStore
    private let jukebox: JukeboxStore
    private var shake = PointerShake()
    private var wasGarlandOn: Bool
    private var showStartedMusic = false
    private var lastIdleSeconds = 0.0
    /// While the screen is hidden, the overlay stops and nothing is checked.
    public private(set) var isPaused = false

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
    /// lights are off or the top side is bare.
    public var shownGarland: Garland? {
        if surprises.performance?.surprise.needsGarland == true {
            if !garland.isOn || garland.garland.pattern(on: .top).isEmpty { return GarlandPreset.classic.garland }
        }
        return garland.isOn ? garland.garland : nil
    }

    /// Hiding the screen ends the night show. When the screen is back, every wait starts anew, so nothing that came due
    /// in the meantime greets the user.
    public func screenChanged(to screen: ScreenState, now: Date) {
        isPaused = screen.isHidden
        if isPaused {
            nightShow.stop()
            playNightMusic()
        } else {
            nightShow.restartWait(now: now)
            surprises.tick(now: now, isQuiet: true)
        }
    }

    /// Starts the night show when it is due. Returns the seconds until the next check, or nil when there is nothing to
    /// wait for. `isDisplayInUse` is asked only when the show is due.
    public func startNightShowWhenIdle(
        now: Date, idleSeconds: Double, isDisplayInUse: @autoclosure () -> Bool
    ) -> Double? {
        guard !isPaused else { return nil }
        return nightShow.startWhenIdle(now: now, idleSeconds: idleSeconds, isDisplayInUse: isDisplayInUse)
    }

    /// Moves everything on. Returns the seconds until the next tick, or nil when the next one comes with the screen.
    public func tick(now: Date, _ surroundings: Surroundings) -> Double? {
        guard !isPaused else { return nil }
        // The idle time only falls when there was input.
        let hadInput = surroundings.idleSeconds < lastIdleSeconds
        lastIdleSeconds = surroundings.idleSeconds
        if nightShow.isRunning {
            if hadInput { nightShow.noticeInput(now: now) }
        } else {
            surprises.tick(now: now, isQuiet: !garland.isOn || surroundings.reducesMotion)
            if snow.isOn, shake.move(to: surroundings.pointerX, at: now.timeIntervalSinceReferenceDate) {
                snow.startSquall()
            }
        }
        // Turning the lights off means now, not after the show.
        if wasGarlandOn, !garland.isOn, surprises.performance?.surprise.needsGarland == true { surprises.stop() }
        wasGarlandOn = garland.isOn
        playNightMusic()
        // A surprise stands still behind the night show.
        if nightShow.isRunning { return Self.restingBeat }
        if surroundings.isUserActive || surprises.performance != nil { return Self.beat }
        return surroundings.idleSeconds < Self.awayAfter ? Self.restingBeat : Self.awayBeat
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
}
