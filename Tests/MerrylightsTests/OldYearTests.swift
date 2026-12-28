import CoreGraphics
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

    @Test func theYearComesFromTheDate() throws {
        #expect(try PictureComparison.theYearShows(in: .oldYear, at: 12, size: Self.size))
    }
}
