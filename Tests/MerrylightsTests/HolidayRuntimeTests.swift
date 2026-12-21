import AppKit
import MerryCore
import Testing

@testable import Merrylights

struct HolidayRuntimeTests {
    /// A timer that isn't set again would let the night show start only once.
    @Test func theNightShowTimerFollowsTheStore() async throws {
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

    private final class Keeper: WallpaperKeeper {
        var looks: [NightWallpaperLook] = []
        func hold(onFailure: @escaping @MainActor (String) -> Void) {}
        func release(onFailure: @escaping @MainActor (String) -> Void) {}
        func releaseAndWait() {}
        func wear(_ look: NightWallpaperLook) { looks.append(look) }
    }

    /// Each setting the night wallpaper shows reaches it when the user changes it.
    @Test func theNightWallpaperFollowsTheSettings() async throws {
        let keeper = Keeper()
        let runtime = Snapshots.makeRuntime(wallpaper: keeper)
        runtime.garland.isOn = false
        runtime.snow.isOn = false
        runtime.start()
        runtime.nightWallpaper.isOn = true
        var expected = NightWallpaperLook()
        let changes: [(HolidayRuntime, inout NightWallpaperLook) -> Void] = [
            { _, _ in },
            {
                $0.nightShow.greeting = "Ho ho ho"; $1.greeting = "Ho ho ho"
            },
            {
                $0.garland.garland = Garland(); $1.garland = Garland()
            },
            {
                $0.garland.size = 60; $1.charmSize = 60
            },
            {
                $0.garland.isRetro = true; $1.isRetro = true
            },
            {
                $0.twinkle.twinkle.pattern = .chase; $1.twinkle.pattern = .chase
            },
            {
                $0.snow.isCalm = true; $1.isSnowCalm = true
            },
        ]
        for (index, change) in changes.enumerated() {
            change(runtime, &expected)
            for _ in 0..<50 where keeper.looks.last != expected { try await Task.sleep(for: .seconds(0.1)) }
            #expect(keeper.looks.last == expected, "Change \(index) didn't arrive")
        }
    }
}
