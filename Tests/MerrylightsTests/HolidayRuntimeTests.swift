import AppKit
import MerryCore
import Testing

@testable import Merrylights

struct HolidayRuntimeTests {
    /// A timer that isn't set again would let the night show start only once.
    @Test func theNightShowTimerFollowsTheStore() async throws {
        let created = Date.now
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
        // The wait counts from the start of the runtime or from the last input, whichever was later. Other tests can hold
        // up the main actor for minutes, and somebody may use the Mac meanwhile.
        let start = try #require(runtime.nightShowTimer).fireDate.addingTimeInterval(-30 * 60)
        #expect((created...Date.now).contains(start))
    }

    @Test func theDecorationsFollowDarkMode() {
        let runtime = Snapshots.makeRuntime()
        runtime.darkMode.isFollowed = true
        runtime.darkMode[switches: .snow] = true
        defer { NSApplication.shared.appearance = nil }
        NSApplication.shared.appearance = NSAppearance(named: .aqua)
        runtime.start()
        #expect(!runtime.garland.isOn)
        #expect(!runtime.snow.isOn)
        NSApplication.shared.appearance = NSAppearance(named: .darkAqua)
        #expect(runtime.garland.isOn)
        #expect(runtime.snow.isOn)
        NSApplication.shared.appearance = NSAppearance(named: .aqua)
        #expect(!runtime.garland.isOn)
        #expect(!runtime.snow.isOn)
    }
}
