import AppKit
import MerryCore

/// Follows whether the Mac is locked and whether its display sleeps. macOS announces both (ADR 0008).
final class ScreenWatch: NSObject {
    private(set) var state = ScreenState(isLocked: false, isAsleep: false) {
        didSet { if state != oldValue { onChange(state) } }
    }
    private let onChange: (ScreenState) -> Void

    init(onChange: @escaping (ScreenState) -> Void) {
        self.onChange = onChange
        super.init()
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(
            self, selector: #selector(displaySlept), name: NSWorkspace.screensDidSleepNotification, object: nil)
        workspace.addObserver(
            self, selector: #selector(displayWoke), name: NSWorkspace.screensDidWakeNotification, object: nil)
        observe("com.apple.screenIsLocked", #selector(macLocked))
        observe("com.apple.screenIsUnlocked", #selector(macUnlocked))
        // The app can start on a locked Mac, and then no announcement comes before the unlock. Reading after the
        // registration misses no change in between.
        let session = CGSessionCopyCurrentDictionary() as? [String: Any]
        state = ScreenState(
            isLocked: session?["CGSSessionScreenIsLocked"] as? Bool ?? false,
            isAsleep: CGDisplayIsAsleep(CGMainDisplayID()) != 0)
    }

    private func observe(_ name: String, _ selector: Selector) {
        // AppKit may hold announcements back while an app is in the background, and this one always is.
        DistributedNotificationCenter.default().addObserver(
            self, selector: selector, name: Notification.Name(name), object: nil,
            suspensionBehavior: .deliverImmediately)
    }

    @objc private func displaySlept() { state.isAsleep = true }
    @objc private func displayWoke() { state.isAsleep = false }
    @objc private func macLocked() { state.isLocked = true }
    @objc private func macUnlocked() { state.isLocked = false }
}
