import AppKit
import MerryCore
import Testing

@testable import Merrylights

struct ScreenWatchTests {
    /// The notification center of the workspace stays inside this process. The one that announces the lock reaches every
    /// app on the Mac, so a test must not post to it.
    @Test func followsTheDisplayIntoSleepAndBack() {
        var states: [Bool] = []
        let watch = ScreenWatch { states.append($0.isAsleep) }
        let center = NSWorkspace.shared.notificationCenter
        center.post(name: NSWorkspace.screensDidSleepNotification, object: nil)
        center.post(name: NSWorkspace.screensDidSleepNotification, object: nil)
        #expect(watch.state.isHidden)
        center.post(name: NSWorkspace.screensDidWakeNotification, object: nil)
        #expect(!watch.state.isAsleep)
        // A test run on a sleeping display starts with true.
        #expect(states.suffix(2) == [true, false])
    }
}
