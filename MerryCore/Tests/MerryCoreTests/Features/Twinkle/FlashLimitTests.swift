import Testing

@testable import MerryCore

struct FlashLimitTests {
    typealias Frame = (seconds: Double, brightness: Double)
    typealias Show = (first: Double, frames: [Frame])

    /// The brightness that a light shows for each frame after the first.
    private func shown(from first: Double, _ frames: [Frame]) -> [Double] {
        var limit = FlashLimit(LightSignal(first))
        return frames.map { frame in
            limit.follow(LightSignal(frame.brightness), after: frame.seconds)
            return limit.brightness
        }
    }

    /// Counts by itself when a light gets visibly brighter, so a mistake in `FlashLimit` can't hide here too.
    private func flashes(from first: Double, _ frames: [Frame], shown: [Double]) -> [Double] {
        var (time, low, high, isRising) = (0.0, first, first, false)
        var flashes: [Double] = []
        for (frame, level) in zip(frames, shown) {
            time += frame.seconds
            low = min(low, level)
            high = max(high, level)
            if isRising, level < high - 0.1 { (isRising, low) = (false, level) }
            // A hair more than the limit's own step, because adding up the times and levels rounds.
            if !isRising, level > low + 0.1 + 1e-9 {
                (isRising, high) = (true, level)
                flashes.append(time)
            }
        }
        return flashes
    }

    /// Whatever asks for light, at whatever frame rate: never a third flash within a second. That is the rule for
    /// photosensitive users, and `FlashLimit.window` is as close to a second as the frames allow.
    @Test func noSignalFlashesALightMoreThanTwiceASecond() {
        let strobe: [Frame] = (0..<400).map { (1.0 / 60, $0.isMultiple(of: 2) ? 0 : 1) }
        let faintStrobe: [Frame] = (0..<400).map { (1.0 / 20, $0.isMultiple(of: 2) ? 0.3 : 0.45) }
        // The first light of a dim start counts too.
        let edges: [Show] = [(1, strobe), (0, strobe.reversed()), (0.3, faintStrobe)]
        forAll(seed: 26, count: 300, edges: edges) { random -> Show in
            let chance = random.double(0...1)
            let first = random.double(0...1)
            var brightness = first
            return (
                first,
                (0..<400).map { _ in
                    if random.bool(chance) { brightness = random.pick([0, 0.05, 0.5, 1, random.double(0...1)]) }
                    return (random.pick([1.0 / 60, 1.0 / 20, 0.2]), brightness)
                }
            )
        } holds: { first, frames in
            let times = flashes(from: first, frames, shown: shown(from: first, frames))
            return zip(times, times.dropFirst(2)).allSatisfy { $1 - $0 >= FlashLimit.window - 1e-9 }
        }
    }

    /// The limit only holds light back. Going dark is always allowed.
    @Test func aLightIsNeverBrighterThanItsSignal() {
        forAll(seed: 27) { random in
            (0..<200).map { _ in (0.05, random.double(0...1)) }
        } holds: { frames in
            zip(frames, shown(from: 1, frames)).allSatisfy { $1 <= $0.brightness }
        }
    }

    /// Every pattern at the fastest tempo, at the frame rate of the garland.
    @Test(arguments: TwinklePattern.allCases)
    func aPatternPassesUntouched(pattern: TwinklePattern) {
        let twinkle = Twinkle(pattern: pattern, tempo: 1)
        for order in 0..<12 {
            let levels = (0..<400).map {
                twinkle.brightness(order: order, of: 12, variant: order, at: Double($0) / 20)
            }
            #expect(shown(from: levels[0], levels.dropFirst().map { (0.05, $0) }) == Array(levels.dropFirst()))
        }
    }

    @Test func theThirdFlashWaitsForTheFirstToPass() {
        // Two flashes at once and the light is dark again, so the third may start exactly one window later.
        let twoFlashes: [Frame] = [(0, 0), (0, 1), (0, 0), (0, 1), (0, 0)]
        let early = shown(from: 1, twoFlashes + [(FlashLimit.window.nextDown, 1)])
        #expect(early == [0, 1, 0, 1, 0, FlashLimit.visibleChange])
        #expect(shown(from: 1, twoFlashes + [(FlashLimit.window, 1)]).last == 1)
    }

    @Test func aChangeThatNobodySeesIsNoFlash() {
        // As much as nobody sees, so none of these uses up a flash.
        let wobble: [Frame] = (0..<8).map { (0.05, $0.isMultiple(of: 2) ? 1 - FlashLimit.visibleChange : 1) }
        #expect(shown(from: 1, wobble + [(0.05, 0), (0.05, 1)]).suffix(2) == [0, 1])
        let glimmer: [Frame] = (0..<8).map { (0.05, $0.isMultiple(of: 2) ? FlashLimit.visibleChange : 0) }
        #expect(shown(from: 1, [(0.05, 0)] + glimmer + [(0.05, 1), (0.05, 0), (0.05, 1)]).suffix(3) == [1, 0, 1])
    }

    @Test func aSignalCanBeDimmedAndSwitched() {
        #expect(LightSignal(0.8).dimmed(to: 0.5) == LightSignal(0.4))
        #expect(LightSignal(0.51).switched(above: 0.5) == LightSignal(1))
        #expect(LightSignal(0.5).switched(above: 0.5) == LightSignal(0))
    }
}
