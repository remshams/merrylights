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

struct CountdownWordingTests {
    @Test func theCountdownHasAHeadlineForEveryDay() {
        #expect(ChristmasCountdown.sleeps(9).headline == "9 sleeps until Christmas")
        #expect(ChristmasCountdown.christmasEve.headline == "One more sleep!")
        #expect(ChristmasCountdown.christmasDay.headline == "Merry Christmas!")
        #expect(ChristmasCountdown.boxingDay.headline == "Leftovers day")
    }
}
