import CoreGraphics
import Foundation
import MerryCore
import Testing

@testable import Merrylights

@MainActor
struct PictureRocketsTests {
    private nonisolated static let size = CGSize(width: 1600, height: 900)

    private static func sky(
        at time: Double, seed: Int = 0, newYear: Int = 2027, size: CGSize = size
    ) -> SpriteBatch {
        var sky = SpriteBatch()
        PictureRocketsShow.addSky(
            StageSet(
                size: size, time: time, surprise: .pictureRockets, seed: seed, garland: nil, fortune: .snail,
                newYear: newYear), to: &sky)
        return sky
    }

    /// Counts the light of all pictures together (ADR 0005). An 8 has the most sparks, and the seed picks the shapes of
    /// the two ordinary bursts. In each shape of a screen, other lights pass the same part of the sky.
    @Test(arguments: [
        (seed: 0, newYear: 2027, size: size), (1, 2888, size), (4, 2027, size),
        (4, 2888, CGSize(width: 900, height: 1600)), (2, 2027, CGSize(width: 1440, height: 900)),
        (3, 2031, CGSize(width: 5120, height: 1440)),
    ])
    func thePicturesFlashAtMostTwiceASecond(seed: Int, newYear: Int, size: CGSize) throws {
        let flashes = try #require(
            SkyFlashes(duration: Surprise.pictureRockets.duration, size: size) {
                Self.sky(at: $0, seed: seed, newYear: newYear, size: size)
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
    @Test func theYearIsNeverMirrored() throws {
        #expect(try Self.differ(Self.sky(at: 5), Self.sky(at: 5, seed: 1)))
        #expect(try !Self.differ(Self.sky(at: 14), Self.sky(at: 14, seed: 1)))
    }

    @Test func theRocketsWriteTheNewYear() throws {
        #expect(try Self.differ(Self.sky(at: 18), Self.sky(at: 18, newYear: 2028)))
    }

    private static func differ(_ one: SpriteBatch, _ other: SpriteBatch) throws -> Bool {
        try PictureComparison.differ(
            PictureComparison.picture(of: one, size: size), PictureComparison.picture(of: other, size: size))
    }
}
