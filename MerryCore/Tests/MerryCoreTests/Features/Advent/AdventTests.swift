import Foundation
import Testing

@testable import MerryCore

struct AdventTests {
    @MainActor private func store(
        _ preferences: InMemoryPreferences = InMemoryPreferences(), celebrating choice: OccasionChoice = .christmas
    ) -> AdventStore {
        let occasions = OccasionStore(preferences: InMemoryPreferences(), calendar: utc)
        occasions.choice = choice
        return AdventStore(preferences: preferences, occasions: occasions, calendar: utc)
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
        let store = self.store()
        #expect(store.hint(on: day(2026, 11, 20)).contains("December 1"))
        #expect(store.hint(on: day(2026, 12, 5)) == "Door 5 is waiting for you.")
        store.open(5, on: day(2026, 12, 5))
        #expect(store.hint(on: day(2026, 12, 5)).contains("tomorrow"))
        store.open(24, on: day(2026, 12, 24))
        #expect(store.hint(on: day(2026, 12, 24)).contains("last door"))
        #expect(store.hint(on: day(2026, 12, 28)).contains("last door"))
    }

    @Test func theAdventCalendarIsForChristmas() {
        #expect(Occasion.christmas.hasAdventCalendar)
        #expect(!Occasion.newYear.hasAdventCalendar)
    }

    @Test @MainActor func noDoorWaitsAtNewYearAndTheOpenOnesStaySaved() {
        let preferences = InMemoryPreferences()
        store(preferences).open(3, on: day(2026, 12, 3))
        let newYear = store(preferences, celebrating: .newYear)
        #expect(newYear.waitingDoor(on: day(2026, 12, 16)) == nil)
        #expect(store(preferences).waitingDoor(on: day(2026, 12, 16)) == 16)
        #expect(store(preferences).isOpen(3, on: day(2026, 12, 16)))
    }

    @Test @MainActor func remembersOpenDoorsForOneYear() {
        let preferences = InMemoryPreferences()
        let store = self.store(preferences)
        #expect(store.waitingDoor(on: day(2026, 12, 3)) == 3)
        #expect(store.open(4, on: day(2026, 12, 3)) == nil)
        #expect(store.open(3, on: day(2026, 12, 3)) != nil)
        #expect(store.waitingDoor(on: day(2026, 12, 3)) == nil)
        let next = self.store(preferences)
        #expect(next.isOpen(3, on: day(2026, 12, 9)))
        #expect(!next.isOpen(3, on: day(2027, 12, 9)))
        next.open(1, on: day(2027, 12, 1))
        #expect(!next.isOpen(3, on: day(2027, 12, 9)))
    }
}
