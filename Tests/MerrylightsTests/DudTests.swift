import CoreGraphics
import MerryCore
import Testing

@testable import Merrylights

struct DudTests {
    /// The fire of the flight and the fish, which all light up over the same windows (ADR 0005).
    @Test(arguments: [CGSize(width: 1600, height: 900), CGSize(width: 1600, height: 2400)], [0, 1])
    func theLateFireworksFlashAtMostTwiceASecond(size: CGSize, seed: Int) throws {
        let flashes = try #require(
            SkyFlashes(duration: Surprise.dud.duration, size: size) { time in
                var sky = SpriteBatch()
                DudShow.addSky(
                    StageSet(size: size, time: time, surprise: .dud, seed: seed, garland: nil, fortune: .snail),
                    to: &sky)
                return sky
            })
        #expect(flashes.inWholeSky <= 2)
        #expect(flashes.inOnePart <= 2)
    }
}
