import CoreGraphics
import Foundation

/// What the Mac reports several times a second.
public struct Surroundings: Equatable, Sendable {
    public var idleSeconds: Double
    public var pointerX: CGFloat
    public var reducesMotion: Bool

    public init(idleSeconds: Double, pointerX: CGFloat, reducesMotion: Bool) {
        self.idleSeconds = idleSeconds
        self.pointerX = pointerX
        self.reducesMotion = reducesMotion
    }
}

/// Lets the stores act on each other: what the user does starts blizzards and ends the night show, and the night show
/// brings its music.
@MainActor
public final class Season {
    /// Input is at most this old when the user is back at the Mac.
    private static let justNow = 0.3

    private let garland: GarlandStore
    private let snow: SnowStore
    private let surprises: SurpriseStore
    private let nightShow: NightShowStore
    private let jukebox: JukeboxStore
    private var shake = PointerShake()
    private var wasGarlandOn: Bool
    private var showStartedMusic = false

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

    /// Call it several times a second. `isDisplayInUse` is asked only when the night show is due.
    public func tick(now: Date, _ surroundings: Surroundings, isDisplayInUse: @autoclosure () -> Bool) {
        if nightShow.isRunning {
            if surroundings.idleSeconds < Self.justNow { nightShow.noticeInput(now: now) }
        } else {
            nightShow.tick(now: now, idleSeconds: surroundings.idleSeconds, isDisplayInUse: isDisplayInUse())
            surprises.tick(now: now, isQuiet: !garland.isOn || surroundings.reducesMotion)
            if snow.isOn, shake.move(to: surroundings.pointerX, at: now.timeIntervalSinceReferenceDate) {
                snow.startSquall()
            }
        }
        // Turning the lights off means now, not after the show.
        if wasGarlandOn, !garland.isOn, surprises.performance?.surprise.needsGarland == true { surprises.stop() }
        wasGarlandOn = garland.isOn
        playNightMusic()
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
