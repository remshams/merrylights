import CoreGraphics
import Foundation
import MerryCore
import Testing

@testable import Merrylights

@MainActor
struct PictureRocketsTests {
    private static let size = CGSize(width: 1600, height: 900)

    private static func sky(at time: Double, seed: Int = 0, newYear: Int = 2027) -> SpriteBatch {
        var sky = SpriteBatch()
        PictureRocketsShow.addSky(
            StageSet(
                size: size, time: time, surprise: .pictureRockets, seed: seed, garland: nil, fortune: .snail,
                newYear: newYear), to: &sky)
        return sky
    }

    /// Counts the light of all pictures together (ADR 0005). An 8 has the most sparks.
    @Test(arguments: [(seed: 0, newYear: 2027), (1, 2888)])
    func thePicturesFlashAtMostTwiceASecond(seed: Int, newYear: Int) throws {
        let flashes = try #require(
            SkyFlashes(duration: Surprise.pictureRockets.duration, size: Self.size) {
                Self.sky(at: $0, seed: seed, newYear: newYear)
            })
        #expect(flashes.inWholeSky <= 2)
        #expect(flashes.inOnePart <= 2)
    }

    @Test func thePicturesBurstApart() {
        #expect(SkyFlashes.mostBursts(of: PictureRocketsShow.bursts) <= 2)
    }

    @Test func theLastSparkIsOutWhenTheShowEnds() {
        #expect(Self.sky(at: Surprise.pictureRockets.duration - 0.1).sprites.isEmpty)
    }

    /// The story runs the other way in every second show, but a year has to be read.
    @Test func theYearInTheSkyIsNeverMirrored() throws {
        func differ(at time: Double) throws -> Bool {
            try PictureComparison.differ(
                PictureComparison.picture(of: Self.sky(at: time), size: Self.size),
                PictureComparison.picture(of: Self.sky(at: time, seed: 1), size: Self.size))
        }
        #expect(try differ(at: 5))
        #expect(try !differ(at: 14))
    }

    @Test func theYearComesFromTheDate() throws {
        #expect(try PictureComparison.theYearShows(in: .pictureRockets, at: 19, size: Self.size))
    }
}
