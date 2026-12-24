import CoreGraphics
import MerryCore
import Testing

@testable import Merrylights

struct SurpriseTests {
    /// A surprise dims the lights on top of their flashing pattern, so a flicker adds to the pattern's flashes and can
    /// trigger seizures (ADR 0005). It may take the lights away and bring them back once.
    @Test(arguments: Surprise.allCases)
    func surprisesDoNotFlickerTheLights(surprise: Surprise) {
        let size = CGSize(width: 1920, height: 1080)
        let layout = GarlandLayout(garland: GarlandPreset.classic.garland, size: size, charmSize: 46)
        let returns = layout.charms.map { charm in
            var rises = 0
            var isRising = false
            var last = 10.0
            for frame in 0..<Int(surprise.duration * 30) {
                let set = StageSet(size: size, time: Double(frame) / 30, surprise: surprise, seed: 0, garland: layout)
                let effects = surprise.show.effects(set)
                // In tenths, because nobody sees smaller changes.
                let power = (effects.power(of: charm) * 10).rounded()
                if power > last, !isRising { rises += 1 }
                if power != last { isRising = power > last }
                last = power
            }
            return rises
        }
        #expect(!returns.isEmpty)
        #expect(returns.allSatisfy { $0 <= 1 }, "Some lights came back \(returns.max() ?? 0) times")
    }

    /// The shows that push the garland. A show that stops pushing leaves the comparison below with nothing to measure,
    /// so the test fails for these. A new show that pushes belongs here too.
    private static let pushers: Set<Surprise> = [
        .cat, .champagne, .christmasPickle, .drone, .nutcracker, .reindeer, .sleigh, .smokerMan, .stuckInChimney,
    ]

    /// A show that runs the other way pushes the garland at the mirror image of the spot where the plain show does,
    /// and the other way.
    @Test(arguments: Surprise.allCases)
    func aMirroredSurprisePushesTheGarlandAtTheMirroredSpot(surprise: Surprise) {
        let size = CGSize(width: 1920, height: 1080)
        let layout = GarlandLayout(garland: GarlandPreset.classic.garland, size: size, charmSize: 46)
        var compared = 0
        for time in stride(from: 0.0, to: surprise.duration, by: 0.1) {
            let plain = surprise.show.effects(
                StageSet(size: size, time: time, surprise: surprise, seed: 0, garland: layout)
            ).pushes
            let mirrored = surprise.show.effects(
                StageSet(size: size, time: time, surprise: surprise, seed: 1, garland: layout)
            ).pushes
            #expect(plain.count == mirrored.count, "\(surprise) at \(time)")
            compared += plain.count
            for (one, other) in zip(plain, mirrored) {
                #expect(abs(one.center.x + other.center.x - size.width) < 0.001, "\(surprise) at \(time)")
                #expect(one.reach == other.reach, "\(surprise) at \(time)")
                #expect(abs(one.strength + other.strength) < 0.001, "\(surprise) at \(time)")
            }
        }
        if Self.pushers.contains(surprise) {
            #expect(compared > 0, "\(surprise) pushed nothing, so there was nothing to compare")
        }
    }
}
