import Testing

@testable import Merrylights

struct FrameClockTests {
    /// A bound below the slowest frame rate would play everything in slow motion.
    @Test(arguments: FrameRate.allCases)
    func everyFrameRateRunsInRealTime(rate: FrameRate) {
        var clock = FrameClock()
        let frame = 1 / Double(rate.rawValue)
        #expect(clock.step(to: 0) == 0)
        #expect(clock.step(to: frame) == frame)
    }

    @Test func aBreakOrAClockThatStepsBackDoesNotJump() {
        var clock = FrameClock()
        _ = clock.step(to: 100)
        #expect(clock.step(to: 160) < 0.5)
        #expect(clock.step(to: 40) == 0)
        #expect(clock.step(to: 40.05) > 0)
    }
}
