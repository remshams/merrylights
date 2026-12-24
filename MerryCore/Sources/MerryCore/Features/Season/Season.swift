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
    var isUserActive: Bool { idleSeconds < 1 }
}

/// Lets the stores act on each other: what the user does starts blizzards and ends the night show, the night show
/// brings its music, and the lights sing along with the music box or with other apps.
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
    /// Seconds that the lights rest when they start to follow something else, such as the music box after another app.
    /// A light may have flashed right before, and flashes of both must not add up.
    static let settling = 1.0
    /// Seconds that the garland of another occasion hangs dark, and that it is lit before its lights start to flash.
    /// Each is longer than one flash at `Twinkle.fastestFlashesPerSecond`.
    static let takeoverDark = 0.6
    static let takeoverLit = 0.8
    /// Seconds in which the lit garland comes up.
    static let takeoverFade = 0.3

    private let garland: GarlandStore
    private let snow: SnowStore
    private let surprises: SurpriseStore
    private let nightShow: NightShowStore
    private let jukebox: JukeboxStore
    private let twinkle: TwinkleStore
    private let listening: ListeningStore
    private var shake = PointerShake()
    private var wasGarlandOn: Bool
    private var showStartedMusic = false
    private var wasNightShowRunning = false
    /// The song that the user had paused when the show started its music. It waits for them again after the show.
    private var songBeforeShow: JukeboxStore.Bookmark?
    private var showMusicEnd = Date.distantPast
    private var lastIdleSeconds = 0.0
    private var lead = Lead.silence
    /// When the lights rested enough to follow the lead, as system uptime.
    private var leadStart = -Double.infinity
    private var lastOccasion: Occasion
    /// When the garland of another occasion took over, as system uptime.
    private var takeoverStart = -Double.infinity

    /// What the lights follow. They twinkle by themselves in silence. A song that starts at another place, after a
    /// seek or going back, counts as another lead too.
    private enum Lead: Equatable { case silence, musicBox(start: Int), otherApps }

    public init(
        garland: GarlandStore, snow: SnowStore, surprises: SurpriseStore, nightShow: NightShowStore,
        jukebox: JukeboxStore, twinkle: TwinkleStore, listening: ListeningStore
    ) {
        self.garland = garland
        self.snow = snow
        self.surprises = surprises
        self.nightShow = nightShow
        self.jukebox = jukebox
        self.twinkle = twinkle
        self.listening = listening
        listening.isMusicBoxPlaying = { [unowned jukebox] in jukebox.isPlaying }
        wasGarlandOn = garland.isOn
        lastOccasion = garland.occasion
    }

    /// What hangs on the screen now, or nil. A surprise that plays with the lights brings a string of its own when the
    /// lights are off or the top side is bare, the standard one of the occasion. The fade preview shows the user's
    /// garland while the lights are off. `time` is on the clock of `GarlandStore.setFadedOpacity`.
    public func shownGarland(at time: Double) -> Garland? {
        if borrowsGarland { return GarlandPreset.standard(for: garland.occasion).garland }
        return garland.isOn || garland.isPreviewingFade(at: time) ? garland.garland : nil
    }

    /// The notes the lights glow with now and how many seconds ago each one started, or nil while no music plays. The
    /// music box goes before other apps. `time` is the system uptime and never goes back.
    public func soundingNotes(at time: Double) -> [(pitch: Int, age: Double)]? {
        let carol = jukebox.soundingNotes
        let notes = carol ?? listening.notes(at: time)
        let newLead: Lead = carol != nil ? .musicBox(start: jukebox.starts) : notes != nil ? .otherApps : .silence
        if newLead != lead {
            lead = newLead
            leadStart = time + Self.settling
        }
        guard let notes else { return time < leadStart ? [] : nil }
        return notes.filter { time - $0.age >= leadStart }
    }

    /// What every light wants while the garland of another occasion takes over, or nil while each light
    /// follows the pattern. The new garland hangs dark, lights up as a whole and then starts to flash. Its lights are
    /// in other places and flash at other times, and the flashes of both garlands must not add up. `time` is the
    /// system uptime and never goes back.
    public func takeover(at time: Double) -> LightSignal? {
        if garland.occasion != lastOccasion {
            lastOccasion = garland.occasion
            takeoverStart = time
        }
        let lit = time - takeoverStart - Self.takeoverDark
        return lit < Self.takeoverLit ? LightSignal(min(max(lit / Self.takeoverFade, 0), 1)) : nil
    }

    /// True while a surprise plays that plays with the lights.
    private var playsWithLights: Bool { surprises.performance?.surprise.needsGarland == true }

    /// True while a surprise shows a garland that isn't the user's, see `shownGarland`.
    public var borrowsGarland: Bool {
        playsWithLights && (!garland.isOn || garland.garland.pattern(on: .top).isEmpty)
    }

    /// True while lights are on the screen that would follow another app's music. The fade preview is too short to
    /// count.
    public var needsOtherApps: Bool {
        twinkle.twinkle.pattern == .singAlong && (garland.isOn || playsWithLights || nightShow.isRunning)
            && !jukebox.isPlaying
    }

    /// Moves everything on. Returns the seconds until the next tick.
    public func tick(now: Date, _ surroundings: Surroundings) -> Double {
        garland.noticeDate(now)
        // The idle time only falls when there was input.
        let hadInput = surroundings.idleSeconds < lastIdleSeconds
        lastIdleSeconds = surroundings.idleSeconds
        let isQuiet = !garland.isOn || surroundings.reducesMotion
        // The night show has fireworks of its own.
        surprises.noticeMidnight(now: now, isQuiet: isQuiet || nightShow.isRunning)
        if nightShow.isRunning {
            if hadInput { nightShow.noticeInput(now: now) }
        } else {
            surprises.tick(now: now, isQuiet: isQuiet)
            if snow.isOn, shake.move(to: surroundings.pointerX, at: now.timeIntervalSinceReferenceDate) {
                // Down there, the user sweeps the snow instead.
                if !(snow.settles && surroundings.isPointerAtGround) { snow.startSquall() }
            }
        }
        // Turning the lights off means now, not after the show.
        if wasGarlandOn, !garland.isOn, playsWithLights { surprises.end() }
        wasGarlandOn = garland.isOn
        playNightMusic(now: now)
        listening.update(isNeeded: needsOtherApps, now: now)
        // A surprise stands still behind the night show.
        if nightShow.isRunning { return Self.restingBeat }
        if surroundings.isUserActive || surprises.performance != nil { return Self.beat }
        return surroundings.idleSeconds < Self.awayAfter ? Self.restingBeat : Self.awayBeat
    }

    /// The user wants the decorations out of the way: the garland fades and a surprise stops. `time` is the system
    /// uptime.
    public func pressFadeShortcut(at time: Double, now: Date) {
        garland.pressFadeShortcut(at: time)
        surprises.stop(now: now)
    }

    /// Does what macOS asks of the music box. The media key that ends the night show must not bring its music back, but
    /// that music has often ended already when macOS passes the command on.
    public func obey(_ command: MediaCommand, now: Date) {
        // A clock that was set back makes the time negative.
        let mayPlay = jukebox.isPlaying || abs(now.timeIntervalSince(showMusicEnd)) >= Self.mediaKeyDelay
        switch command {
        case .pause: jukebox.pause()
        case .seek(let seconds): jukebox.seek(to: seconds)
        case .play: if mayPlay { jukebox.start() }
        case .toggle: if mayPlay { jukebox.toggle() }
        case .next: if mayPlay { jukebox.next() }
        case .previous: if mayPlay { jukebox.previous() }
        }
    }

    /// Music that the show started ends with the show. Music the user started goes on. The show decides once, when it
    /// starts, so the user can pause the music during the show.
    private func playNightMusic(now: Date) {
        guard nightShow.isRunning != wasNightShowRunning else { return }
        wasNightShowRunning = nightShow.isRunning
        if nightShow.isRunning {
            guard jukebox.playsInNightShow, !jukebox.isPlaying else { return }
            songBeforeShow = jukebox.bookmark
            jukebox.startByItself()
            showStartedMusic = true
        } else if showStartedMusic {
            if let songBeforeShow { jukebox.pause(at: songBeforeShow) } else { jukebox.stop() }
            showStartedMusic = false
            showMusicEnd = now
        }
    }
}
