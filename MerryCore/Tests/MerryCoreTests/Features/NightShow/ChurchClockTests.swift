import Foundation
import Testing

@testable import MerryCore

struct ChurchClockTests {
    private func clock(_ hour: Int, _ minute: Int, second: Double = 0) -> ChurchClock {
        ChurchClock(
            at: day(2026, 12, 31, hour: hour).addingTimeInterval(Double(minute) * 60 + second), calendar: utc)
    }

    @Test(arguments: [0, 12, 24]) func bothHandsPointToTwelveAtMidnightAndNoon(hour: Int) {
        #expect(clock(hour, 0).hourHand == 0)
        #expect(clock(hour, 0).minuteHand == 0)
    }

    @Test func theHourHandIsBetweenTwoHoursAtHalfPast() {
        #expect(clock(3, 30).hourHand == 3.5 / 12)
        #expect(clock(3, 30).minuteHand == 0.5)
        #expect(clock(15, 30) == clock(3, 30))
    }

    /// The big show starts when both hands reach twelve, and not a second earlier.
    @Test func theHandsMoveOnceAMinute() {
        #expect(clock(23, 59) == clock(23, 59, second: 59.9))
        #expect(clock(23, 59).minuteHand == 59.0 / 60)
        #expect(clock(23, 59).hourHand == 719.0 / 720)
        #expect(clock(24, 0) == clock(24, 0, second: 59.9))
        #expect(clock(24, 1).minuteHand == 1.0 / 60)
        #expect(clock(24, 1).hourHand == 1.0 / 720)
    }

    /// In Berlin, the clocks step back from three to two at 01:00 GMT on 25 October 2026.
    @Test func theHandsStepBackWithTheClock() throws {
        var berlin = utc
        berlin.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
        let step = day(2026, 10, 25, hour: 1)
        #expect(ChurchClock(at: step.addingTimeInterval(-60), calendar: berlin) == clock(2, 59))
        #expect(ChurchClock(at: step, calendar: berlin) == clock(2, 0))
    }

    /// India is five and a half hours ahead of GMT, which moves both hands.
    @Test func theHandsFollowTheTimeZone() throws {
        var kolkata = utc
        kolkata.timeZone = try #require(TimeZone(identifier: "Asia/Kolkata"))
        #expect(ChurchClock(at: day(2026, 12, 31, hour: 12), calendar: kolkata) == clock(17, 30))
    }

    /// The hour hand goes once around while the minute hand goes twelve times.
    @Test func theHandsAgree() {
        forAll(seed: 31, edges: [0, 719, 720, 1439]) {
            $0.int(0...1439)
        } holds: { minute in
            let clock = clock(0, minute)
            let turns = clock.hourHand * 12
            return (0..<1).contains(clock.hourHand) && (0..<1).contains(clock.minuteHand)
                && abs(turns - Double(minute / 60 % 12) - clock.minuteHand) < 1e-9
        }
    }
}
