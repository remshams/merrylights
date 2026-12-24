import Foundation
import Testing

@testable import MerryCore

struct OccasionTests {
    /// The first and last days of New Year, and the days around them, down to the second.
    @Test func newYearGoesFrom27DecemberTo1January() {
        let newYear = day(2026, 12, 27, hour: 0)
        let christmas = day(2027, 1, 2, hour: 0)
        #expect(Occasion(on: newYear.addingTimeInterval(-1), calendar: utc) == .christmas)
        #expect(Occasion(on: newYear, calendar: utc) == .newYear)
        #expect(Occasion(on: day(2026, 12, 31), calendar: utc) == .newYear)
        #expect(Occasion(on: christmas.addingTimeInterval(-1), calendar: utc) == .newYear)
        #expect(Occasion(on: christmas, calendar: utc) == .christmas)
    }

    /// Counts the days from 27 December instead of reading the month and the day, as the rule does.
    @Test func everyOtherDayIsChristmas() {
        let edges = [
            day(2026, 1, 27), day(2026, 1, 31), day(2026, 11, 27), day(2026, 11, 30), day(2026, 12, 1),
            day(2026, 12, 26), day(2027, 2, 1), day(2028, 2, 29),
        ]
        forAll(seed: 40, count: 1000, edges: edges) { random in
            day(random.int(2000...2100), 1, 1, hour: 0).addingTimeInterval(random.double(0...366 * 86_400))
        } holds: { date in
            let year = utc.component(.year, from: date)
            let isNewYear = [year - 1, year].contains { start in
                (0..<6 * 86_400).contains(date.timeIntervalSince(day(start, 12, 27, hour: 0)))
            }
            return Occasion(on: date, calendar: utc) == (isNewYear ? .newYear : .christmas)
        }
    }
}

@MainActor
struct OccasionStoreTests {
    private let preferences = InMemoryPreferences()

    private func store() -> OccasionStore { OccasionStore(preferences: preferences, calendar: utc) }

    @Test func theDateDecidesForANewUser() {
        let store = store()
        #expect(store.choice == .automatic)
        #expect(store.occasion(on: day(2026, 12, 26)) == .christmas)
        #expect(store.occasion(on: day(2026, 12, 27)) == .newYear)
    }

    @Test(arguments: [day(2026, 7, 1), day(2026, 12, 16), day(2026, 12, 28), day(2027, 1, 1)])
    func theChoiceGoesBeforeTheDate(date: Date) {
        let store = store()
        store.choice = .christmas
        #expect(store.occasion(on: date) == .christmas)
        store.choice = .newYear
        #expect(store.occasion(on: date) == .newYear)
    }

    @Test func onlyWhatBelongsToChristmasCanBeKept() {
        let store = store()
        for (date, now, other) in [
            (day(2026, 12, 26), Occasion.christmas, Occasion.newYear), (day(2026, 12, 27), .newYear, .christmas),
        ] {
            for keepsChristmas in [false, true] {
                #expect(store.isOn(now, on: date, keepsChristmas: keepsChristmas))
                let isKept = keepsChristmas && other == .christmas
                #expect(store.isOn(other, on: date, keepsChristmas: keepsChristmas) == isKept)
            }
        }
    }

    /// It counts in the store's calendar. In Auckland, 27 December begins half a day earlier than in Greenwich.
    @Test func theUsersCalendarDecidesWhenADayBegins() throws {
        var auckland = utc
        auckland.timeZone = try #require(TimeZone(identifier: "Pacific/Auckland"))
        let store = OccasionStore(preferences: preferences, calendar: auckland)
        #expect(store.occasion(on: day(2026, 12, 26, hour: 10)) == .christmas)
        #expect(store.occasion(on: day(2026, 12, 26, hour: 12)) == .newYear)
    }

    @Test func theChoiceSurvivesARestart() {
        store().choice = .newYear
        #expect(store().choice == .newYear)
    }

    @Test func theCountdownFollowsTheOccasion() {
        let store = store()
        #expect(store.countdown(on: day(2026, 12, 26)) == "Leftovers day")
        #expect(store.countdown(on: day(2026, 12, 27)) == "5 sleeps until New Year")
        #expect(store.countdown(on: day(2027, 1, 2)) == "357 sleeps until Christmas")
        store.choice = .christmas
        #expect(store.countdown(on: day(2026, 12, 27)) == "363 sleeps until Christmas")
        store.choice = .newYear
        #expect(store.countdown(on: day(2026, 12, 16)) == "16 sleeps until New Year")
        #expect(store.countdown(on: day(2027, 1, 2)) == "364 sleeps until New Year")
    }

    /// The year changes a day after New Year's Day, together with the countdown.
    @Test(arguments: [
        (day(2026, 12, 27), 2027), (day(2026, 12, 31, hour: 23), 2027), (day(2027, 1, 1, hour: 0), 2027),
        (day(2027, 1, 1, hour: 23), 2027), (day(2027, 1, 2, hour: 0), 2028), (day(2026, 7, 1), 2027),
    ])
    func theNewYearIsTheOneThatTheCountdownCountsTo(date: Date, year: Int) {
        #expect(store().newYear(on: date) == year)
    }

    /// Midnight in Auckland comes half a day before the one in Greenwich.
    @Test func newYearsMidnightIsTheOneOfTheUsersCalendar() throws {
        let midnight = day(2027, 1, 1, hour: 0)
        #expect(store().newYearsMidnight(on: day(2026, 12, 31, hour: 23)) == midnight)
        #expect(store().newYearsMidnight(on: day(2027, 1, 1, hour: 23)) == midnight)
        #expect(store().newYearsMidnight(on: day(2027, 1, 2, hour: 0)) == day(2028, 1, 1, hour: 0))
        var auckland = utc
        auckland.timeZone = try #require(TimeZone(identifier: "Pacific/Auckland"))
        let there = OccasionStore(preferences: preferences, calendar: auckland)
        #expect(there.newYearsMidnight(on: midnight) == midnight.addingTimeInterval(-13 * 3600))
    }
}

struct CountdownTests {
    @Test(arguments: [
        (day(2026, 12, 16), ChristmasCountdown.sleeps(9)), (day(2026, 12, 24), .christmasEve),
        (day(2026, 12, 25), .christmasDay), (day(2026, 12, 26), .boxingDay), (day(2026, 12, 27), .sleeps(363)),
        (day(2027, 1, 1), .sleeps(358)), (day(2026, 12, 23, hour: 23), .sleeps(2)),
    ])
    func countsTheSleepsUntilChristmas(date: Date, expected: ChristmasCountdown) {
        #expect(ChristmasCountdown(on: date, calendar: utc) == expected)
    }

    @Test(arguments: [
        (day(2026, 12, 27, hour: 0), NewYearCountdown.sleeps(5)), (day(2026, 12, 30, hour: 23), .sleeps(2)),
        (day(2026, 12, 31, hour: 0), .newYearsEve), (day(2026, 12, 31, hour: 23), .newYearsEve),
        (day(2027, 1, 1, hour: 0), .newYearsDay), (day(2027, 1, 2), .sleeps(364)), (day(2026, 12, 1), .sleeps(31)),
        (day(2026, 10, 31), .sleeps(62)),
    ])
    func countsTheSleepsUntilNewYear(date: Date, expected: NewYearCountdown) {
        #expect(NewYearCountdown(on: date, calendar: utc) == expected)
    }
}

struct OccasionWordingTests {
    @Test func theCountdownHasAHeadlineForEveryDay() {
        #expect(ChristmasCountdown.sleeps(9).headline == "9 sleeps until Christmas")
        #expect(ChristmasCountdown.christmasEve.headline == "One more sleep!")
        #expect(ChristmasCountdown.christmasDay.headline == "Merry Christmas!")
        #expect(ChristmasCountdown.boxingDay.headline == "Leftovers day")
        #expect(NewYearCountdown.sleeps(5).headline == "5 sleeps until New Year")
        #expect(NewYearCountdown.newYearsEve.headline == "See you at midnight!")
        #expect(NewYearCountdown.newYearsDay.headline == "Happy New Year!")
    }

    @Test func everyChoiceReadsDifferently() {
        expectDistinctWording(OccasionChoice.allCases.map(\.name))
    }
}
