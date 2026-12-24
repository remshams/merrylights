import Foundation
import Observation

/// Decides when a surprise happens and which one.
@MainActor
@Observable
public final class SurpriseStore {
    private static let key = "surprises"
    /// The pace is saved as a single value, so the switch needs a key of its own.
    private static let christmasKey = "keepsChristmasSurprises"
    /// The first surprise comes soon after the start, so a new user sees one.
    private static let firstWait = 45.0
    /// A tick that comes later than this many seconds after midnight is too late for the fireworks. The Mac slept, for
    /// example.
    static let midnightPatience = 60.0
    /// Seconds. A clock that steps back by less was only corrected.
    static let clockCorrection = 3600.0

    private let preferences: any PreferenceStorage
    private let occasions: OccasionStore
    private let calendar: Calendar
    @ObservationIgnored private var random: SeededRandom
    @ObservationIgnored private var deck = Deck<Surprise>()
    @ObservationIgnored private var fortunes = Deck<Fortune>()
    @ObservationIgnored private var next: Date?
    /// The last New Year's midnight that a tick noticed.
    @ObservationIgnored private var lastMidnight: Date?

    public private(set) var performance: Performance?
    public var pace: SurprisePace {
        didSet {
            guard pace != oldValue else { return }
            preferences.save(pace, for: Self.key)
            next = nil
        }
    }
    /// Lets the Christmas surprises turn up by themselves at New Year too.
    public var keepsChristmas: Bool {
        didSet { if keepsChristmas != oldValue { preferences.save(keepsChristmas, for: Self.christmasKey) } }
    }

    public init(
        preferences: any PreferenceStorage, occasions: OccasionStore, now: Date, seed: UInt64,
        calendar: Calendar = .autoupdatingCurrent
    ) {
        self.preferences = preferences
        self.occasions = occasions
        self.calendar = calendar
        random = SeededRandom(seed: seed)
        pace = preferences.load(Self.key, fallback: .sometimes)
        keepsChristmas = preferences.load(Self.christmasKey, fallback: false)
        next = now.addingTimeInterval(Self.firstWait)
    }

    /// Whether the surprises of a category can turn up by themselves on a day.
    public func turnsUp(_ category: SurpriseCategory, on date: Date) -> Bool {
        guard let occasion = category.occasion else { return true }
        return occasions.isOn(occasion, on: date, keepsChristmas: keepsChristmas)
    }

    /// Starts a surprise now, in place of one that is running. Without a choice, the deck picks one that can turn up.
    public func play(_ surprise: Surprise? = nil, now: Date) {
        if let surprise { deck.discard(surprise) }
        let chosen =
            surprise ?? deck.deal(from: Surprise.allCases.filter { turnsUp($0.category, on: now) }, using: &random)
        let seed = Int(random.next() % 1000)
        // Another surprise would use up a fortune that nobody sees.
        let fortune = chosen == .leadPouring ? fortunes.deal(from: Fortune.allCases, using: &random) : .snail
        performance = Performance(surprise: chosen, start: now, seed: seed, fortune: fortune, calendar: calendar)
        next = nil
    }

    /// Lights the fireworks when the year begins, in place of a surprise that is running. Call it at every tick.
    /// `isQuiet` holds them back for good, because it takes notice of midnight either way. So they never start late, and
    /// only once when macOS corrects the clock.
    func noticeMidnight(now: Date, isQuiet: Bool) {
        let midnight = occasions.newYearsMidnight(on: now)
        // The clock was far ahead, so the real midnight is still to come.
        if now < midnight - Self.clockCorrection { lastMidnight = nil }
        guard midnight != lastMidnight, (0..<Self.midnightPatience).contains(now.timeIntervalSince(midnight)) else {
            return
        }
        lastMidnight = midnight
        if !isQuiet, pace != .never { play(.fireworks, now: now) }
    }

    /// True while a surprise plays that the user can stop.
    public var canStop: Bool { performance.map { $0.stoppedAt == nil } ?? false }

    /// The user wants the surprise out of the way. It stands still and goes away.
    public func stop(now: Date) { performance?.stop(at: now) }

    /// Ends the surprise at once.
    func end() { performance = nil }

    /// Ends a finished show and starts the next one when its time has come. `isQuiet` holds surprises back, for
    /// example while the lights are off.
    public func tick(now: Date, isQuiet: Bool = false) {
        if let performance {
            if performance.isOver(at: now) { self.performance = nil }
            return
        }
        guard let wait = pace.wait else { return }
        // A due date beyond the longest wait means that the clock stepped back.
        guard let due = next, due.timeIntervalSince(now) <= max(wait.upperBound, Self.firstWait) else {
            next = now.addingTimeInterval(.random(in: wait, using: &random))
            return
        }
        guard now >= due else { return }
        if isQuiet { next = nil } else { play(now: now) }
    }
}
