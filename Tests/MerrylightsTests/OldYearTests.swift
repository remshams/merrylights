import CoreGraphics
import Foundation
import MerryCore
import Testing

@testable import Merrylights

@MainActor
struct OldYearTests {
    private static let size = CGSize(width: 1600, height: 900)

    private static func set(at time: Double, seed: Int = 0, newYear: Int = 2027) -> StageSet {
        StageSet(
            size: size, time: time, surprise: .oldYear, seed: seed, garland: nil, fortune: .snail, newYear: newYear)
    }

    @Test(arguments: [
        (2027, [2, 0, 2, 6], [2, 0, 2, 7], 3), (2030, [2, 0, 2, 9], [2, 0, 3, 0], 2),
        (2100, [2, 0, 9, 9], [2, 1, 0, 0], 1), (3000, [2, 9, 9, 9], [3, 0, 0, 0], 0),
    ])
    func allDigitsFromTheFirstChangeOnMove(newYear: Int, old: [Int], new: [Int], change: Int) {
        let row = OldYearShow.Row(Self.set(at: 0, newYear: newYear))
        #expect(row.old == old)
        #expect(row.new == new)
        #expect(row.change == change)
    }

    /// Most shows run the other way in every second performance. This one can't, because a year has to be read.
    @Test func theDigitsAreNeverMirrored() throws {
        for time in [6.0, 14, 18] {
            let pictures = try [0, 1].map { seed in
                try PictureComparison.picture(size: Self.size) {
                    OldYearShow.draw(Self.set(at: time, seed: seed), $0)
                }
            }
            #expect(!PictureComparison.differ(pictures[0], pictures[1]))
        }
    }

    /// From the performance to the screen. A year that gets lost on the way would be wrong in a year from now.
    @Test func theYearComesFromTheDate() throws {
        let scene = ScreenScene(sprites: Snapshots.makeRuntime().sprites)
        let pictures = try [2026, 2027].map { year in
            let start = try #require(Calendar.current.date(from: DateComponents(year: year, month: 12, day: 30)))
            let decorations = Decorations(
                look: GarlandLook(garland: GarlandPreset.classic.garland, size: 46), showsGarland: false,
                weather: Weather(amount: 0), squallCount: 0, performance: Performance(surprise: .oldYear, start: start))
            return try PictureComparison.picture(size: Self.size) {
                scene.drawSurprise(decorations, in: $0, size: Self.size, date: start.addingTimeInterval(12))
            }
        }
        #expect(PictureComparison.differ(pictures[0], pictures[1]))
    }
}
