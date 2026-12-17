import Foundation
import Testing

@testable import MerryCore

struct AdventTests {
    @Test(arguments: [
        (day(2026, 12, 16), ChristmasCountdown.sleeps(9)), (day(2026, 12, 24), .christmasEve),
        (day(2026, 12, 25), .christmasDay), (day(2026, 12, 26), .boxingDay), (day(2026, 12, 27), .sleeps(363)),
        (day(2027, 1, 1), .sleeps(358)), (day(2026, 12, 23, hour: 23), .sleeps(2)),
    ])
    func countsTheSleeps(date: Date, expected: ChristmasCountdown) {
        #expect(ChristmasCountdown(on: date, calendar: utc) == expected)
    }

    @Test func doorsOpenOnTheirDayAndStayOpenUntilNewYear() {
        #expect(AdventCalendar.canOpen(16, on: day(2026, 12, 16), calendar: utc))
        #expect(!AdventCalendar.canOpen(17, on: day(2026, 12, 16), calendar: utc))
        #expect(AdventCalendar.canOpen(24, on: day(2026, 12, 31), calendar: utc))
        #expect(!AdventCalendar.canOpen(1, on: day(2026, 11, 30), calendar: utc))
        #expect(!AdventCalendar.canOpen(1, on: day(2027, 1, 1), calendar: utc))
        #expect(!AdventCalendar.canOpen(25, on: day(2026, 12, 25), calendar: utc))
    }

    @Test func theHouseHasEveryDoorOnce() {
        #expect(AdventCalendar.arrangement.sorted() == Array(1...24))
        #expect(Set(AdventCalendar.days.map { AdventCalendar.treat(behind: $0).text }).count == 24)
    }

    @Test func dayBoundTreatsSitBehindTheirDay() {
        #expect(AdventCalendar.treat(behind: 16).text.contains("1965"))
        #expect(AdventCalendar.treat(behind: 22).text.contains("1882"))
        #expect(AdventCalendar.treat(behind: 24).gift == .carol(.silentNight))
    }

    @Test @MainActor func theHintFitsTheDay() {
        let store = AdventStore(preferences: InMemoryPreferences(), calendar: utc)
        #expect(store.hint(on: day(2026, 11, 20)).contains("December 1"))
        #expect(store.hint(on: day(2026, 12, 5)) == "Door 5 is waiting for you.")
        store.open(5, on: day(2026, 12, 5))
        #expect(store.hint(on: day(2026, 12, 5)).contains("tomorrow"))
        store.open(24, on: day(2026, 12, 24))
        #expect(store.hint(on: day(2026, 12, 24)).contains("last door"))
        #expect(store.hint(on: day(2026, 12, 28)).contains("last door"))
    }

    @Test @MainActor func remembersOpenDoorsForOneYear() {
        let preferences = InMemoryPreferences()
        let store = AdventStore(preferences: preferences, calendar: utc)
        #expect(store.waitingDoor(on: day(2026, 12, 3)) == 3)
        #expect(store.open(4, on: day(2026, 12, 3)) == nil)
        #expect(store.open(3, on: day(2026, 12, 3)) != nil)
        #expect(store.waitingDoor(on: day(2026, 12, 3)) == nil)
        let next = AdventStore(preferences: preferences, calendar: utc)
        #expect(next.isOpen(3, on: day(2026, 12, 9)))
        #expect(!next.isOpen(3, on: day(2027, 12, 9)))
        next.open(1, on: day(2027, 12, 1))
        #expect(!next.isOpen(3, on: day(2027, 12, 9)))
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
        SurpriseStore(preferences: preferences, now: start, seed: 4)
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

@MainActor
struct NightShowStoreTests {
    private let start = day(2026, 12, 16)

    /// A store that waits two minutes.
    private func store() -> NightShowStore {
        let store = NightShowStore(preferences: InMemoryPreferences(), now: start)
        store.idleMinutes = 2
        return store
    }

    @Test func checksAgainWhenTheIdleTimeCanBeOver() {
        let store = store()
        let later = start.addingTimeInterval(3600)
        #expect(store.startWhenIdle(now: later, idleSeconds: 30, isDisplayInUse: false) == 90)
        #expect(store.startWhenIdle(now: later, idleSeconds: 119, isDisplayInUse: false) == 1)
        #expect(!store.isRunning)
        #expect(store.startWhenIdle(now: later, idleSeconds: 120, isDisplayInUse: false) == nil)
        #expect(store.startedAt == later)
    }

    @Test func waitsWhileAFilmIsOn() {
        let store = store()
        let later = start.addingTimeInterval(3600)
        var questions = 0
        let film = {
            questions += 1
            return true
        }
        _ = store.startWhenIdle(now: later, idleSeconds: 119, isDisplayInUse: film())
        #expect(questions == 0)
        #expect(store.startWhenIdle(now: later, idleSeconds: 500, isDisplayInUse: film()) == 30)
        #expect(questions == 1)
        #expect(!store.isRunning)
    }

    @Test func waitsTheWholeIdleTimeAfterTheLaunch() {
        let store = store()
        let soon = start.addingTimeInterval(50)
        #expect(store.startWhenIdle(now: soon, idleSeconds: 9000, isDisplayInUse: false) == 70)
        #expect(!store.isRunning)
        _ = store.startWhenIdle(now: start.addingTimeInterval(120), idleSeconds: 9000, isDisplayInUse: false)
        #expect(store.isRunning)
    }

    @Test func checksNothingWhileTheShowRuns() {
        let store = store()
        store.start(now: start)
        let later = start.addingTimeInterval(3600)
        #expect(store.startWhenIdle(now: later, idleSeconds: 30, isDisplayInUse: false) == nil)
        #expect(store.startedAt == start)
    }

    @Test func neverStartsByItselfWhenTurnedOff() {
        let preferences = InMemoryPreferences()
        NightShowStore(preferences: preferences, now: start).idleMinutes = nil
        let store = NightShowStore(preferences: preferences, now: start)
        let later = start.addingTimeInterval(100_000)
        #expect(store.startWhenIdle(now: later, idleSeconds: 100_000, isDisplayInUse: false) == nil)
        #expect(!store.isRunning)
    }

    @Test func inputEndsTheShowAfterAMoment() {
        let store = NightShowStore(preferences: InMemoryPreferences(), now: start)
        store.start(now: start)
        store.noticeInput(now: start.addingTimeInterval(0.5))
        #expect(store.isRunning)
        store.noticeInput(now: start.addingTimeInterval(2))
        #expect(!store.isRunning)
    }
}
