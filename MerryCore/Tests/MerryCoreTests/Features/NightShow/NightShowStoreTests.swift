import Foundation
import Testing

@testable import MerryCore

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
