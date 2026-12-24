import Foundation
import Testing

@testable import MerryCore

@MainActor
struct NightShowStoreTests {
    private let start = day(2026, 12, 16)

    private func store(_ preferences: InMemoryPreferences) -> NightShowStore {
        NightShowStore(
            preferences: preferences, occasions: OccasionStore(preferences: preferences, calendar: utc), now: start)
    }

    /// A store that waits two minutes.
    private func store() -> NightShowStore {
        let store = store(InMemoryPreferences())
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
        store(preferences).idleMinutes = nil
        let store = store(preferences)
        let later = start.addingTimeInterval(100_000)
        #expect(store.startWhenIdle(now: later, idleSeconds: 100_000, isDisplayInUse: false) == nil)
        #expect(!store.isRunning)
    }

    @Test func inputEndsTheShowAfterAMoment() {
        let store = store(InMemoryPreferences())
        store.start(now: start)
        store.noticeInput(now: start.addingTimeInterval(0.5))
        #expect(store.isRunning)
        store.noticeInput(now: start.addingTimeInterval(2))
        #expect(!store.isRunning)
    }

    @Test func eachOccasionHasItsOwnGreeting() {
        let preferences = InMemoryPreferences()
        let store = store(preferences)
        let newYear = day(2026, 12, 27)
        #expect(store[greetingOn: day(2026, 12, 26)] == "Merry Christmas!")
        #expect(store[greetingOn: newYear] == "Happy New Year!")
        store[greetingOn: newYear] = "Guten Rutsch!"
        #expect(store[greetingOn: start] == "Merry Christmas!")
        store[greetingOn: start] = "Frohe Weihnachten!"
        #expect(store[greetingOn: newYear] == "Guten Rutsch!")
        let next = self.store(preferences)
        #expect(next[greetingOn: start] == "Frohe Weihnachten!")
        #expect(next[greetingOn: day(2027, 1, 1)] == "Guten Rutsch!")
    }

    @Test func theGreetingFollowsTheChosenOccasion() {
        let preferences = InMemoryPreferences()
        let occasions = OccasionStore(preferences: preferences, calendar: utc)
        let store = NightShowStore(preferences: preferences, occasions: occasions, now: start)
        occasions.choice = .newYear
        #expect(store[greetingOn: start] == "Happy New Year!")
    }

    /// Settings from before there was a greeting for New Year.
    @Test func aGreetingFromBeforeStaysTheChristmasGreeting() {
        let preferences = InMemoryPreferences()
        preferences.set(Data(#"{"idleMinutes":5,"greeting":"Ho ho ho"}"#.utf8), for: "nightShow")
        let store = store(preferences)
        #expect(store[greetingOn: start] == "Ho ho ho")
        #expect(store[greetingOn: day(2026, 12, 31)] == "Happy New Year!")
        #expect(store.idleMinutes == 5)
    }

    @Test func theVillageBelongsToTheOccasion() {
        let store = store()
        #expect(store.village(on: day(2026, 12, 26)) == .christmas)
        #expect(store.village(on: day(2026, 12, 27)) == .newYear(year: 2027))
        #expect(store.village(on: day(2027, 1, 1)) == .newYear(year: 2027))
        #expect(store.village(on: day(2027, 1, 2)) == .christmas)
    }

    /// How many rockets rise in an hour that begins at a date.
    private func rocketsInAnHour(_ store: NightShowStore, from date: Date) -> Int {
        store.rockets(at: date.addingTimeInterval(3600), life: 3600).count
    }

    @Test func rocketsRiseOnlyAtNewYear() {
        let store = store()
        let quiet = rocketsInAnHour(store, from: day(2026, 12, 27, hour: 3))
        #expect(quiet > 0)
        #expect(rocketsInAnHour(store, from: day(2026, 12, 26)) == 0)
        #expect(rocketsInAnHour(store, from: day(2027, 1, 1)) == quiet)
        #expect(rocketsInAnHour(store, from: day(2027, 1, 2)) == 0)
        #expect(rocketsInAnHour(store, from: day(2026, 12, 31, hour: 18)) > 2 * quiet)
        #expect(rocketsInAnHour(store, from: day(2027, 1, 1, hour: 0)) > 8 * quiet)
    }

    /// Whoever starts it by hand doesn't wait for the next small show.
    @Test func aSmallShowOpensTheNightShowOnNewYearsEve() {
        let store = store()
        let evening = day(2026, 12, 31, hour: 20).addingTimeInterval(400)
        func rockets(after date: Date) -> Int { store.rockets(at: date.addingTimeInterval(50), life: 50).count }
        #expect(rockets(after: evening) < 10)
        store.start(now: evening)
        #expect(rockets(after: evening) >= 49)
        #expect(rockets(after: evening.addingTimeInterval(100)) < 10)
    }

    /// Fireworks go by the date, so the Christmas village has them too. Whoever chose New Year has single rockets on
    /// every day, but only one New Year's Eve.
    @Test func theChosenOccasionAddsRocketsButTakesNoneAway() {
        let preferences = InMemoryPreferences()
        let occasions = OccasionStore(preferences: preferences, calendar: utc)
        let store = NightShowStore(preferences: preferences, occasions: occasions, now: start)
        let midnight = day(2027, 1, 1, hour: 0)
        let big = rocketsInAnHour(store, from: midnight)
        let quiet = rocketsInAnHour(store, from: day(2026, 12, 28))
        occasions.choice = .christmas
        #expect(store.village(on: midnight) == .christmas)
        #expect(rocketsInAnHour(store, from: midnight) == big)
        #expect(rocketsInAnHour(store, from: day(2026, 12, 28)) == quiet)
        #expect(rocketsInAnHour(store, from: day(2026, 12, 10)) == 0)
        occasions.choice = .newYear
        #expect(rocketsInAnHour(store, from: midnight) == big)
        #expect(rocketsInAnHour(store, from: day(2026, 12, 10)) == quiet)
        #expect(rocketsInAnHour(store, from: day(2026, 12, 11, hour: 0)) == quiet)
    }
}
