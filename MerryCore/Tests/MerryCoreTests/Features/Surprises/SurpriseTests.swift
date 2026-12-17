import Foundation
import Testing

@testable import MerryCore

struct AdventSundaysTests {
    @Test(arguments: [
        (day(2026, 11, 28), 4), (day(2026, 11, 29), 1), (day(2026, 12, 5), 1), (day(2026, 12, 6), 2),
        (day(2026, 12, 13), 3), (day(2026, 12, 19), 3), (day(2026, 12, 20), 4), (day(2026, 12, 31), 4),
        (day(2027, 1, 6), 4),
    ])
    func aCandleBurnsForEveryAdventSunday(date: Date, candles: Int) {
        #expect(AdventSundays.count(on: date, calendar: utc) == candles)
    }

    /// When Christmas Day is a Sunday, the fourth Sunday of Advent is a week before it.
    @Test func adventStartsAWeekEarlierWhenChristmasIsASunday() {
        #expect(AdventSundays.count(on: day(2022, 11, 26), calendar: utc) == 4)
        #expect(AdventSundays.count(on: day(2022, 11, 27), calendar: utc) == 1)
        #expect(AdventSundays.count(on: day(2022, 12, 18), calendar: utc) == 4)
    }

    /// When Christmas Day is a Monday, the fourth Sunday of Advent is the day before it.
    @Test func adventEndsTheDayBeforeWhenChristmasIsAMonday() {
        #expect(AdventSundays.count(on: day(2023, 12, 3), calendar: utc) == 1)
        #expect(AdventSundays.count(on: day(2023, 12, 23), calendar: utc) == 3)
        #expect(AdventSundays.count(on: day(2023, 12, 24), calendar: utc) == 4)
    }

    @Test func aPerformanceCountsTheCandlesOnTheDayItStarts() {
        let performance = Performance(surprise: .cat, start: day(2026, 12, 12, hour: 23), calendar: utc)
        #expect(performance.adventSundays == 2)
    }
}

struct SurpriseTraditionTests {
    @Test func everySurpriseComesFromItsTradition() {
        let german: Set<Surprise> = [
            .nutcracker, .smokerMan, .candlePyramid, .nikolausBoots, .christkind, .adventWreath, .candleArch,
            .christmasPickle,
        ]
        let wild: Set<Surprise> = [.stuckInChimney, .penguinRace, .yeti, .drone]
        for surprise in Surprise.allCases {
            let expected: SurpriseTradition =
                german.contains(surprise) ? .german : wild.contains(surprise) ? .wild : .classic
            #expect(surprise.tradition == expected, "\(surprise)")
        }
    }
}

struct SurpriseDeckTests {
    /// Deals, and surprises the user asks for in between, which the deck discards. Nil deals.
    private static func session(_ random: inout SeededRandom) -> (seed: UInt64, turns: [Surprise?]) {
        let turns = (0..<random.int(1...40)).map { _ in random.bool(0.8) ? nil : random.pick(Surprise.allCases) }
        return (random.next(), turns)
    }

    /// Also across decks: a new deck must not start with the card that ended the old one.
    @Test func noSurpriseComesRightAfterItself() {
        let threeDecks = (seed: UInt64(0), turns: [Surprise?](repeating: nil, count: Surprise.allCases.count * 3))
        forAll(seed: 11, edges: [threeDecks], Self.session) { session in
            var random = SeededRandom(seed: session.seed)
            var deck = SurpriseDeck()
            var last: Surprise?
            return session.turns.allSatisfy { asked in
                let surprise: Surprise
                if let asked {
                    deck.discard(asked)
                    surprise = asked
                } else {
                    surprise = deck.deal(using: &random)
                    guard surprise != last else { return false }
                }
                last = surprise
                return true
            }
        }
    }

    @Test func aSurpriseTheUserAskedForLeavesTheDeck() throws {
        var random = SeededRandom(seed: 1)
        var deck = SurpriseDeck()
        let first = deck.deal(using: &random)
        let asked = try #require(Surprise.allCases.first { $0 != first })
        deck.discard(asked)
        let rest = (0..<Surprise.allCases.count - 2).map { _ in deck.deal(using: &random) }
        #expect(Set(rest) == Set(Surprise.allCases).subtracting([first, asked]))
    }
}

@MainActor
struct SurpriseStoreTests {
    private let start = day(2026, 12, 16)

    private func store(_ preferences: InMemoryPreferences = InMemoryPreferences()) -> SurpriseStore {
        SurpriseStore(preferences: preferences, now: start, seed: 4, calendar: utc)
    }

    /// In the store's calendar it is still Saturday, the day before the second Sunday of Advent.
    @Test func aShowCountsTheAdventSundaysInTheStoresCalendar() {
        let store = store()
        store.play(.adventWreath, now: day(2026, 12, 5, hour: 23))
        #expect(store.performance?.adventSundays == 1)
    }

    @Test func theFirstSurpriseComesWithinAMinute() {
        let store = store()
        store.tick(now: start.addingTimeInterval(30))
        #expect(store.performance == nil)
        store.tick(now: start.addingTimeInterval(60))
        #expect(store.performance != nil)
    }

    @Test func everySurpriseComesUpBeforeOneRepeats() {
        let store = store()
        var seen: [Surprise] = []
        var now = start
        while seen.count < Surprise.allCases.count * 2 {
            now += 1
            let before = store.performance
            store.tick(now: now)
            if before == nil, let performance = store.performance { seen.append(performance.surprise) }
        }
        #expect(Set(seen.prefix(Surprise.allCases.count)).count == Surprise.allCases.count)
        for (first, second) in zip(seen, seen.dropFirst()) { #expect(first != second) }
    }

    @Test func aShowEndsAfterItsDuration() {
        let store = store()
        store.play(.cat, now: start)
        store.tick(now: start.addingTimeInterval(Surprise.cat.duration - 0.1))
        #expect(store.performance?.surprise == .cat)
        store.tick(now: start.addingTimeInterval(Surprise.cat.duration))
        #expect(store.performance == nil)
    }

    @Test func nothingHappensByItselfWhenTheUserWantsToAsk() {
        let preferences = InMemoryPreferences()
        store(preferences).pace = .never
        let store = store(preferences)
        store.tick(now: start.addingTimeInterval(100_000))
        #expect(store.performance == nil)
        store.play(now: start)
        #expect(store.performance != nil)
    }

    @Test func quietTimeHoldsSurprisesBack() {
        let store = store()
        store.tick(now: start.addingTimeInterval(60), isQuiet: true)
        store.tick(now: start.addingTimeInterval(61))
        #expect(store.performance == nil)
    }
}

struct SurpriseWordingTests {
    @Test(arguments: [
        Surprise.allCases.map(\.name), Surprise.allCases.map(\.blurb), SurprisePace.allCases.map(\.name),
        SurpriseTradition.allCases.map(\.name),
    ])
    func everyChoiceReadsDifferently(texts: [String]) {
        expectDistinctWording(texts)
    }
}
