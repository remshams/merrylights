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
    @Test(arguments: 0..<50)
    func aNewDeckDoesNotStartWithTheLastCard(seed: UInt64) {
        var random = SeededRandom(seed: seed)
        var deck = SurpriseDeck()
        let dealt = (0..<Surprise.allCases.count * 3).map { _ in deck.deal(using: &random) }
        for (first, second) in zip(dealt, dealt.dropFirst()) { #expect(first != second) }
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

    @Test func startsAfterTheIdleTimeUnlessAFilmIsOn() {
        let store = NightShowStore(preferences: InMemoryPreferences(), now: start)
        store.idleMinutes = 5
        let later = start.addingTimeInterval(3600)
        store.tick(now: later, idleSeconds: 299, isDisplayInUse: false)
        #expect(!store.isRunning)
        store.tick(now: later, idleSeconds: 300, isDisplayInUse: true)
        #expect(!store.isRunning)
        store.tick(now: later, idleSeconds: 300, isDisplayInUse: false)
        #expect(store.isRunning)
    }

    @Test func waitsTheWholeIdleTimeAfterTheLaunch() {
        let store = NightShowStore(preferences: InMemoryPreferences(), now: start)
        store.idleMinutes = 5
        store.tick(now: start.addingTimeInterval(299), idleSeconds: 9000, isDisplayInUse: false)
        #expect(!store.isRunning)
        store.tick(now: start.addingTimeInterval(300), idleSeconds: 9000, isDisplayInUse: false)
        #expect(store.isRunning)
    }

    @Test func neverStartsByItselfWhenTurnedOff() {
        let preferences = InMemoryPreferences()
        NightShowStore(preferences: preferences, now: start).idleMinutes = nil
        let store = NightShowStore(preferences: preferences, now: start)
        store.tick(now: start.addingTimeInterval(100_000), idleSeconds: 100_000, isDisplayInUse: false)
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
