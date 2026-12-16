import MerryCore
import Testing

@testable import Merrylights

struct HolidayRuntimeTests {
    /// While the Mac is locked, the runtime has no timers to look at.
    private static var isScreenHidden: Bool { ScreenWatch { _ in }.state.isHidden }

    /// A timer that isn't set again would let the night show start only once.
    @Test(.enabled("The Mac must be unlocked and its display awake.") { await !isScreenHidden })
    func theNightShowTimerFollowsTheStore() async throws {
        let runtime = Snapshots.makeRuntime()
        // Nothing to draw, so this test doesn't slow down the ones that measure.
        runtime.garland.isOn = false
        runtime.snow.isOn = false
        runtime.start()
        #expect(runtime.nightShowTimer != nil)
        runtime.nightShow.idleMinutes = nil
        try await Task.sleep(for: .seconds(0.2))
        #expect(runtime.nightShowTimer == nil)
        runtime.nightShow.idleMinutes = 30
        try await Task.sleep(for: .seconds(0.2))
        let wait = try #require(runtime.nightShowTimer).fireDate.timeIntervalSinceNow
        // The wait counts from the start of the runtime, however long ago the last input was.
        #expect((1700...1800).contains(wait))
    }
}
