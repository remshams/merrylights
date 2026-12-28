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
        let frames = (0..<Int(surprise.duration * 30)).map { frame in
            surprise.show.effects(
                StageSet(
                    size: size, time: Double(frame) / 30, surprise: surprise, seed: 0, garland: layout, fortune: .snail)
            )
        }
        let returns = layout.charms.map { charm in
            var rises = 0
            var isRising = false
            var last = 10.0
            for effects in frames {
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

    /// The cork puts out one light for about three seconds, and it comes back.
    @Test func theCorkPutsOneLightOutForAWhile() {
        let size = CGSize(width: 1920, height: 1080)
        let layout = GarlandLayout(garland: GarlandPreset.midnight.garland, size: size, charmSize: 46)
        var darkFrames = 0
        for frame in 0..<Int(Surprise.champagne.duration * 30) {
            let set = StageSet(
                size: size, time: Double(frame) / 30, surprise: .champagne, seed: 0, garland: layout, fortune: .snail)
            let effects = ChampagneShow.effects(set)
            let dark = layout.charms.filter { effects.power(of: $0) == 0 }
            #expect(dark.count <= 1)
            #expect(dark.allSatisfy { $0.charm.isLight })
            darkFrames += dark.count
        }
        #expect((75...105).contains(darkFrames), "\(darkFrames) of 30 a second")
        let end = StageSet(
            size: size, time: Surprise.champagne.duration, surprise: .champagne, seed: 0, garland: layout,
            fortune: .snail)
        #expect(layout.charms.allSatisfy { ChampagneShow.effects(end).power(of: $0) == 1 })
    }

    /// The shows that push the garland. A show that stops pushing leaves the comparison below with nothing to measure,
    /// so the test fails for these. A new show that pushes belongs here too.
    private static let pushers: Set<Surprise> = [
        .cat, .champagne, .christmasPickle, .drone, .dud, .longFuse, .nutcracker, .reindeer, .sleigh, .smokerMan,
        .stuckInChimney,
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
                StageSet(size: size, time: time, surprise: surprise, seed: 0, garland: layout, fortune: .snail)
            ).pushes
            let mirrored = surprise.show.effects(
                StageSet(size: size, time: time, surprise: surprise, seed: 1, garland: layout, fortune: .snail)
            ).pushes
            #expect(plain.count == mirrored.count, "\(surprise) at \(time)")
            compared += plain.count
            // The spool rolls along the cable, and that isn't the same on both sides of the garland.
            let leeway = surprise == .longFuse && time < LongFuseShow.isLaid ? 15 : 0.001
            for (one, other) in zip(plain, mirrored) {
                #expect(abs(one.center.x + other.center.x - size.width) < leeway, "\(surprise) at \(time)")
                #expect(one.reach == other.reach, "\(surprise) at \(time)")
                #expect(abs(one.strength + other.strength) < 0.001, "\(surprise) at \(time)")
            }
        }
        if Self.pushers.contains(surprise) {
            #expect(compared > 0, "\(surprise) pushed nothing, so there was nothing to compare")
        }
    }

    /// Each scene starts where the last one ended. Only a bang may hide a jump.
    @Test(arguments: [CGSize(width: 1000, height: 560), CGSize(width: 1600, height: 900)])
    func theMouseAndThePenguinNeverJump(size: CGSize) {
        func set(_ surprise: Surprise) -> StageSet {
            StageSet(size: size, time: 0, surprise: surprise, seed: 0, garland: nil, fortune: .snail)
        }
        let (fuse, dud) = (set(.longFuse), set(.dud))
        let route = LongFuseShow.route(fuse)
        expectSteady(fuse, except: [LongFuseShow.bursts, LongFuseShow.bang]) { set in
            let pose = LongFuseShow.pose(set, route)
            return (pose.place, pose.angle)
        }
        expectSteady(dud, except: [DudShow.bursts]) { set in
            let actor = DudShow.actor(set)
            return (actor.place, actor.angle)
        }
    }

    private func expectSteady(
        _ set: StageSet, except bangs: [Double], figure: (StageSet) -> (place: CGPoint, angle: Double)
    ) {
        let step = 0.001
        var last = figure(set)
        for time in stride(from: step, to: set.duration, by: step) {
            let next = figure(set.at(time))
            defer { last = next }
            if bangs.contains(where: { abs($0 - time) < 2 * step }) { continue }
            let way = hypot(next.place.x - last.place.x, next.place.y - last.place.y)
            #expect(way < 8, "\(set.surprise) moves by \(way) at \(time)")
            // A full turn looks like none.
            let turn = abs(sin((next.angle - last.angle) / 2))
            #expect(turn < 0.1, "\(set.surprise) turns by \(turn) at \(time)")
        }
    }
}
