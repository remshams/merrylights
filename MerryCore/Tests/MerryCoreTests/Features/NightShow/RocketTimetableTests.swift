import Foundation
import Testing

@testable import MerryCore

struct RocketTimetableTests {
    private static let hour = 3600.0

    /// The launches in a stretch of time, in seconds since midnight.
    private func launches(from start: Double, to end: Double, opening: Double? = nil) -> [Double] {
        RocketTimetable.rockets(at: end, life: end - start, opening: opening).map { end - $0.age }
    }

    /// Three minutes, because a pause of the quiet days doesn't fit into one. The first number is in minutes from
    /// midnight. Each is a minute after the pace changed or before it does, because a small show lasts that long.
    @Test(arguments: [
        (-390, 4), (-363, 4), (-359, 15), (-63, 15), (-59, 22), (-33, 22), (-29, 36), (-3, 36), (0, 180), (7, 180),
        (11, 60), (17, 60), (21, 36), (27, 36), (31, 18), (57, 18), (61, 12), (87, 12), (91, 6), (117, 6), (120, 4),
        (1200, 4),
    ])
    func theShowGrowsUntilMidnightAndFadesAfterwards(minute: Int, rockets: Int) {
        let start = Double(minute) * 60
        #expect(abs(launches(from: start, to: start + 180).count - rockets) <= 1)
    }

    /// The first rocket of each part comes only when the part begins.
    @Test func theBigShowLastsTenMinutes() {
        #expect(launches(from: -5, to: 0).count <= 1)
        #expect(launches(from: 0, to: 600).count == 600)
    }

    /// Whoever isn't there at midnight sees one of them.
    @Test func aSmallShowOfAMinuteComesAgainAndAgain() {
        let minutes = (-7 * 60..<3 * 60).filter { launches(from: Double($0) * 60, to: Double($0) * 60 + 60).count > 50 }
        let everyQuarter = Array(stride(from: -360, to: -60, by: 15)) + Array(stride(from: 30, to: 120, by: 15))
        let everyFiveMinutes = Array(stride(from: -60, to: 0, by: 5)) + Array(stride(from: 10, to: 30, by: 5))
        #expect(minutes == (everyQuarter + everyFiveMinutes + Array(0..<10)).sorted())
    }

    /// Only from 18:00 to 02:00. The numbers are in minutes from midnight.
    @Test(arguments: [(-400, 1), (-355, 60), (-8, 60), (3, 60), (100, 60), (130, 1)])
    func aSmallShowOpensTheNightShow(minute: Int, rockets: Int) {
        let opening = Double(minute) * 60 + 7.4
        #expect(abs(launches(from: opening, to: opening + 60, opening: opening).count - rockets) <= 1)
        // Before and after it, the rockets come as if the show had been running for hours.
        let after = (opening + 60, opening + 120)
        #expect(launches(from: after.0, to: after.1, opening: opening) == launches(from: after.0, to: after.1))
        let before = (opening - 60, opening - 1)
        #expect(launches(from: before.0, to: before.1, opening: opening) == launches(from: before.0, to: before.1))
    }

    /// Bursts may flare up at most twice a second (ADR 0005), and all rockets take the same time to burst.
    @Test func noRocketComesRightAfterAnother() {
        for opening in [nil, -5000.7, 5000.2] {
            let launches = launches(from: -7 * Self.hour, to: 3 * Self.hour, opening: opening)
            #expect(launches.count > 3000)
            #expect(zip(launches, launches.dropFirst()).allSatisfy { $1 - $0 >= 0.5 })
        }
    }

    /// A rocket in the air stays the same from one moment to the next, also when a small show opens the night show.
    @Test func everyRocketFliesOnWithoutAJump() {
        // Around each change of the pace, and one day before and after midnight.
        let edges = (RocketTimetable.phases.dropFirst().map(\.start) + [-86_400, 86_400]).map(Double.init)
            .flatMap { (edge: Double) -> [Double] in [edge, edge + 0.3, edge + 3] }
        forAll(seed: 46, count: 300, edges: edges) { random in
            random.double(-4 * 86_400...86_400)
        } holds: { (time: Double) -> Bool in
            let openings: [Double?] = [nil, time - 3, time + 0.1, time - 59]
            return openings.allSatisfy { fliesOn(at: time, opening: $0) }
        }
    }

    private func fliesOn(at time: Double, opening: Double?) -> Bool {
        let (life, step) = (6.0, 0.25)
        let now = RocketTimetable.rockets(at: time, life: life, opening: opening)
        let next = RocketTimetable.rockets(at: time + step, life: life, opening: opening)
        let flying = now.filter { $0.age + step < life }
        let old = next.filter { $0.age >= step }
        return flying.count == old.count
            && zip(flying, old).allSatisfy {
                $0.number == $1.number && $0.x == $1.x && $0.scale == $1.scale && abs($0.age + step - $1.age) < 1e-6
            }
    }

    @Test func theOldestRocketComesFirst() {
        let ages = RocketTimetable.rockets(at: 599, life: 6).map(\.age)
        #expect(ages.count > 3)
        #expect(ages == ages.sorted(by: >))
        #expect(ages.allSatisfy { $0 >= 0 && $0 < 6 })
    }

    @Test func theBigShowHasBiggerBursts() throws {
        let quiet = RocketTimetable.rockets(at: -Self.hour, life: Self.hour).map(\.scale)
        let big = RocketTimetable.rockets(at: 600, life: 599).map(\.scale)
        #expect(try #require(big.min()) > #require(quiet.max()))
        #expect(try #require(quiet.min()) > 0.8)
    }

    /// Bursts that overlap in time are in different parts of the sky and never leave it.
    @Test func neighborsBurstFarApart() {
        let rockets = RocketTimetable.rockets(at: 600, life: 1200)
        #expect(rockets.allSatisfy { (0.1...0.9).contains($0.x) && $0.number >= 0 })
        #expect(zip(rockets, rockets.dropFirst()).allSatisfy { abs($0.x - $1.x) > 0.2 })
        #expect(Set(rockets.map { Int($0.x * 10) }).count == 8)
        #expect(zip(rockets, rockets.dropFirst()).allSatisfy { $0.number != $1.number })
    }
}
