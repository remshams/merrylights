import AppKit
import IOKit.pwr_mgt
import MerryCore

/// Reads the state of the desktop. None of it needs a privacy permission.
enum Desktop {
    /// The open windows of all apps on all screens, front to back, in points from the top left of the first screen.
    /// `front` is the frontmost window of the app in front, or nil when that app shows none.
    static func windows() -> (all: [DesktopWindow], front: CGRect?) {
        guard
            let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[CFString: Any]]
        else { return ([], nil) }
        let app = NSWorkspace.shared.frontmostApplication?.processIdentifier
        var front: CGRect?
        let all = list.compactMap { window -> DesktopWindow? in
            // Ordinary windows are on layer 0. Menus, the Dock and our own overlay are on others.
            guard window[kCGWindowLayer] as? Int == 0, let id = window[kCGWindowNumber] as? Int,
                (window[kCGWindowAlpha] as? Double ?? 0) > 0.1,
                let bounds = window[kCGWindowBounds] as? NSDictionary,
                let frame = CGRect(dictionaryRepresentation: bounds), frame.width > 100, frame.height > 60
            else { return nil }
            if front == nil, let app, window[kCGWindowOwnerPID] as? pid_t == app { front = frame }
            return DesktopWindow(id: id, frame: frame)
        }
        return (all, front)
    }

    /// The top left of `area` in the coordinates of `windows`. AppKit counts from the bottom left of the first screen.
    static func topLeft(of area: CGRect) -> CGPoint {
        CGPoint(x: area.minX, y: (NSScreen.screens.first?.frame.maxY ?? 0) - area.maxY)
    }

    /// The pointer in points from the top left of `area`, or nil when it is on another screen.
    static func pointer(in area: CGRect) -> CGPoint? {
        let location = NSEvent.mouseLocation
        guard area.insetBy(dx: -1, dy: -1).contains(location) else { return nil }
        return CGPoint(x: location.x - area.minX, y: area.maxY - location.y)
    }

    /// Seconds since the last key press. Which key it was stays unknown, so this needs no permission.
    static var secondsSinceKeyPress: Double {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
    }

    /// Seconds since the last key press, click or pointer movement.
    static var idleSeconds: Double {
        guard let any = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: any)
    }

    /// Calls `change` with true for dark mode, now and each time macOS switches. It stops with the observation.
    /// The app's appearance follows the system as long as the app sets none of its own.
    static func observeDarkMode(_ change: @escaping @MainActor (Bool) -> Void) -> NSKeyValueObservation {
        NSApplication.shared.observe(\.effectiveAppearance, options: [.initial]) { app, _ in
            // AppKit changes the appearance on the main thread.
            MainActor.assumeIsolated {
                change(app.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua)
            }
        }
    }

    /// True while an app keeps the display awake, as video players and calls do.
    static var isDisplayInUse: Bool {
        var status: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsStatus(&status) == kIOReturnSuccess,
            let levels = status?.takeRetainedValue() as? [String: Int]
        else { return false }
        return (levels[kIOPMAssertionTypePreventUserIdleDisplaySleep] ?? 0) > 0
    }
}
