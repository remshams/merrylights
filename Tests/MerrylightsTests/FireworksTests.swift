import CoreGraphics
import MerryCore
import Testing

@testable import Merrylights

struct FireworksTests {
    private static let size = CGSize(width: 1600, height: 900)

    /// Counts all rockets together (ADR 0005). The seeds go through every order of the shapes.
    @Test(arguments: [Surprise.fireworks, .twelveGrapes], 0..<5)
    func theSkyFlashesAtMostTwiceASecond(surprise: Surprise, seed: Int) throws {
        let flashes = try #require(
            SkyFlashes(duration: surprise.duration, size: Self.size) { Self.sky(of: surprise, at: $0, seed: seed) })
        #expect(flashes.inWholeSky <= 2)
        #expect(flashes.inOnePart <= 2)
    }

    @Test func theTimetablesKeepTheBurstsApart() {
        #expect(SkyFlashes.mostBursts(of: FireworksShow.launches.map(\.time)) <= 2)
        #expect(SkyFlashes.mostBursts(of: TwelveGrapesShow.launches.map(\.time)) <= 2)
    }

    @Test func theLastSparkIsOutWhenTheShowEnds() {
        #expect(Self.sky(of: .fireworks, at: Surprise.fireworks.duration - 0.1, seed: 0).sprites.isEmpty)
    }

    private static func sky(of surprise: Surprise, at time: Double, seed: Int) -> SpriteBatch {
        var sky = SpriteBatch()
        surprise.show.addSky(
            StageSet(size: size, time: time, surprise: surprise, seed: seed, garland: nil, fortune: .snail), to: &sky)
        return sky
    }

    // MARK: The measurement

    /// The light goes on and off in one part of the sky, so it flashes there and in the whole sky.
    @Test(arguments: [1, 2, 3, 5]) func aFlickerIsCounted(flashesPerSecond: Int) throws {
        let flashes = try #require(
            SkyFlashes(duration: 3, size: Self.size) { time in
                let isOn = (time * Double(flashesPerSecond)).truncatingRemainder(dividingBy: 1) >= 0.5
                return Self.light(isOn ? [0] : [])
            })
        #expect(flashes.inWholeSky == flashesPerSecond)
        #expect(flashes.inOnePart == flashesPerSecond)
    }

    /// Each light goes on once, but together they flash too often.
    @Test func lightsInDifferentPlacesAddUp() throws {
        let flashes = try #require(
            SkyFlashes(duration: 2, size: Self.size) { time in
                let step = time / 0.25
                return Self.light(step.truncatingRemainder(dividingBy: 1) >= 0.5 ? [Int(step)] : [])
            })
        #expect(flashes.inWholeSky == 4)
        #expect(flashes.inOnePart == 1)
    }

    /// The midnight show has bigger bursts than a common rocket.
    @Test func aHugeFlashDoesNotHideTheFlickerAfterIt() throws {
        let flashes = try #require(
            SkyFlashes(duration: 4, size: Self.size) { time in
                if time < 1 { return Self.light([0], radius: 3000) }
                return Self.light((time * 3).truncatingRemainder(dividingBy: 1) >= 0.5 ? [0] : [])
            })
        #expect(flashes.inWholeSky == 3)
        #expect(flashes.inOnePart == 3)
    }

    @Test func rocketsThatAreLaunchedTogetherAreOneBurst() {
        #expect(SkyFlashes.mostBursts(of: [3, 3.05, 0, 0.5, 1]) == 2)
        #expect(SkyFlashes.mostBursts(of: [0, 0.3, 0.6, 0.9, 1.2]) == 4)
    }

    /// A portrait screen is taller than it is wide.
    @Test func theLowerEndOfATallSkyCounts() throws {
        let flashes = try #require(
            SkyFlashes(duration: 1, size: CGSize(width: 900, height: 1600)) { time in
                SpriteBatch(
                    sprites: time < 0.5
                        ? [] : [.disc(at: CGPoint(x: 450, y: 1500), radius: 100, color: SIMD4(1, 1, 1, 1))])
            })
        #expect(flashes.inWholeSky == 1)
    }

    @Test func aDarkSkyHasNothingToMeasure() {
        #expect(SkyFlashes(duration: 1, size: Self.size) { _ in SpriteBatch() } == nil)
    }

    private static func light(_ places: [Int], radius: CGFloat = 40) -> SpriteBatch {
        SpriteBatch(
            sprites: places.map {
                .disc(at: CGPoint(x: 150 + $0 * 200, y: 450), radius: radius, color: SIMD4(1, 1, 1, 1))
            })
    }
}
