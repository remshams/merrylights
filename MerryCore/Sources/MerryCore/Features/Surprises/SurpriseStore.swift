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

    private let preferences: any PreferenceStorage
    private let occasions: OccasionStore
    private let calendar: Calendar
    @ObservationIgnored private var random: SeededRandom
    @ObservationIgnored private var deck = SurpriseDeck()
    @ObservationIgnored private var next: Date?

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
        return occasion == occasions.occasion(on: date) || occasion == .christmas && keepsChristmas
    }

    /// Starts a surprise now, in place of one that is running. Without a choice, the deck picks one that can turn up.
    public func play(_ surprise: Surprise? = nil, now: Date) {
        if let surprise { deck.discard(surprise) }
        let chosen =
            surprise ?? deck.deal(from: Surprise.allCases.filter { turnsUp($0.category, on: now) }, using: &random)
        performance = Performance(
            surprise: chosen, start: now, seed: Int(random.next() % 1000), calendar: calendar)
        next = nil
    }

    func stop() { performance = nil }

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
