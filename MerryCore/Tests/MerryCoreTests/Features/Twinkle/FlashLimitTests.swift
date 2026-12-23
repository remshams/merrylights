import Testing

@testable import MerryCore

struct FlashLimitTests {
    typealias Frame = (seconds: Double, brightness: Double)

    /// The brightness that a light shows for each frame. It is dark before the first one.
    private func shown(_ frames: [Frame]) -> [Double] {
        var limit = FlashLimit()
        return frames.map { frame in
            limit.follow(LightSignal(frame.brightness), after: frame.seconds)
            return limit.brightness
        }
    }

    /// Whatever asks for light, at whatever frame rate. That is the rule for photosensitive users, and
    /// `FlashLimit.window` is as close to a second as the frames allow. A fourth flash never comes within a full second.
    @Test func noSignalFlashesALightMoreThanTwiceASecond() {
        let strobe: [Frame] = (0..<400).map { (1.0 / 60, $0.isMultiple(of: 2) ? 0 : 1) }
        let faintStrobe: [Frame] = (0..<400).map { (1.0 / 20, $0.isMultiple(of: 2) ? 0.3 : 0.45) }
        forAll(seed: 26, count: 300, edges: [strobe, strobe.reversed(), faintStrobe]) { random -> [Frame] in
            let chance = random.double(0...1)
            var brightness = 1.0
            return (0..<400).map { _ in
                if random.bool(chance) { brightness = random.pick([0, 0.05, 0.5, 1, random.double(0...1)]) }
                return (random.pick([1.0 / 60, 1.0 / 20, 0.2]), brightness)
            }
        } holds: { frames in
            var time = 0.0
            var counter = FlashCounter(isLit: false)
            for (frame, level) in zip(frames, shown(frames)) {
                time += frame.seconds
                counter.see(level, at: time)
            }
            let flashes = counter.flashes
            return zip(flashes, flashes.dropFirst(2)).allSatisfy { $1 - $0 >= FlashLimit.window - 1e-9 }
                && zip(flashes, flashes.dropFirst(3)).allSatisfy { $1 - $0 > 1 }
        }
    }

    /// The limit only holds light back. Going dark is always allowed.
    @Test func aLightIsNeverBrighterThanItsSignal() {
        forAll(seed: 27) { random in
            (0..<200).map { _ in (0.05, random.double(0...1)) }
        } holds: { frames in
            zip(frames, shown(frames)).allSatisfy { $1 <= $0.brightness }
        }
    }

    /// Every pattern at the fastest tempo, at the frame rate of the garland. The lights come up long before.
    @Test(arguments: TwinklePattern.allCases)
    func aPatternPassesUntouched(pattern: TwinklePattern) {
        let twinkle = Twinkle(pattern: pattern, tempo: 1)
        for order in 0..<12 {
            let levels = (0..<400).map {
                twinkle.signal(order: order, of: 12, variant: order, at: Double($0) / 20).brightness
            }
            let start: Frame = (FlashLimit.window, levels[0])
            #expect(shown([start, start] + levels.map { (0.05, $0) }).dropFirst(2) == levels[...])
        }
    }

    @Test func aFlashWaitsForTheOneBefore() {
        let oneFlash: [Frame] = [(0, 1), (0, 0)]
        #expect(shown(oneFlash + [(FlashLimit.shortestGap.nextDown, 1)]) == [1, 0, FlashLimit.visibleChange])
        #expect(shown(oneFlash + [(FlashLimit.shortestGap, 1)]) == [1, 0, 1])
    }

    @Test func theThirdFlashWaitsForTheFirstToPass() {
        let twoFlashes: [Frame] = [(0, 1), (0, 0), (0.5, 1), (0, 0)]
        let rest = FlashLimit.window - 0.5
        #expect(shown(twoFlashes + [(rest - 0.001, 1)]) == [1, 0, 1, 0, FlashLimit.visibleChange])
        #expect(shown(twoFlashes + [(rest, 1)]).last == 1)
    }

    /// Neither end of the wobble uses up a flash, so the two that follow aren't held back.
    @Test func aChangeThatNobodySeesIsNoFlash() {
        let glimmer: [Frame] = (0..<8).map { (0, $0.isMultiple(of: 2) ? FlashLimit.visibleChange : 0) }
        #expect(shown(glimmer + [(0, 1)]).last == 1)
        let wobble: [Frame] = (0..<8).map { (0, $0.isMultiple(of: 2) ? 1 : 1 - FlashLimit.visibleChange) }
        #expect(shown(wobble + [(FlashLimit.shortestGap, 0), (0, 1)]).suffix(2) == [0, 1])
    }

    @Test func aSignalCanBeDimmedAndSwitched() {
        #expect(LightSignal(0.8).dimmed(to: 0.5) == LightSignal(0.4))
        #expect(LightSignal(0.51).switched(above: 0.5) == LightSignal(1))
        #expect(LightSignal(0.5).switched(above: 0.5) == LightSignal(0))
    }
}
