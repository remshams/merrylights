import Foundation
import Observation

/// Decides when a surprise happens and which one.
@MainActor
@Observable
public final class SurpriseStore {
    private static let key = "surprises"
    /// The first surprise comes soon after the start, so a new user sees one.
    private static let firstWait = 45.0

    private let preferences: any PreferenceStorage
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

    public init(preferences: any PreferenceStorage, now: Date, seed: UInt64) {
        self.preferences = preferences
        random = SeededRandom(seed: seed)
        pace = preferences.load(Self.key, fallback: .sometimes)
        next = now.addingTimeInterval(Self.firstWait)
    }

    /// Starts a surprise now, in place of one that is running. Without a choice, the deck picks.
    public func play(_ surprise: Surprise? = nil, now: Date) {
        if let surprise { deck.discard(surprise) }
        let chosen = surprise ?? deck.deal(using: &random)
        performance = Performance(surprise: chosen, start: now, seed: Int(random.next() % 1000))
        next = nil
    }

    func stop() { performance = nil }

    /// Plans a new surprise in place of one that came due while nobody could see it.
    func skipMissed(now: Date) {
        if let next, next < now { self.next = nil }
    }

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
