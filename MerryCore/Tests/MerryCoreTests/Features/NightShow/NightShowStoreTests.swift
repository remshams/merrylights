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
}
