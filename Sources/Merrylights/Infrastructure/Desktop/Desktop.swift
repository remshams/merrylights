import AppKit
import IOKit.pwr_mgt
import MerryCore

/// Reads the state of the desktop. None of it needs a privacy permission.
enum Desktop {
    /// The open windows of all apps on all screens, front to back, in points from the top left of the first screen.
    static func windows() -> [DesktopWindow] {
        guard
            let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[CFString: Any]]
        else { return [] }
        return list.compactMap { window in
            // Ordinary windows are on layer 0. Menus, the Dock and our own overlay are on others.
            guard window[kCGWindowLayer] as? Int == 0, let id = window[kCGWindowNumber] as? Int,
                (window[kCGWindowAlpha] as? Double ?? 0) > 0.1,
                let bounds = window[kCGWindowBounds] as? NSDictionary,
                let frame = CGRect(dictionaryRepresentation: bounds), frame.width > 100, frame.height > 60
            else { return nil }
            return DesktopWindow(id: id, frame: frame)
        }
    }

    /// The top left of `area` in the coordinates of `windows`. AppKit counts from the bottom left of the first screen.
    static func topLeft(of area: CGRect) -> CGPoint {
        CGPoint(x: area.minX, y: (NSScreen.screens.first?.frame.maxY ?? 0) - area.maxY)
    }

    /// The pointer in points from the top left of `area`, or nil when it is on another screen.
    static func pointer(in area: CGRect) -> CGPoint? { point(NSEvent.mouseLocation, in: area) }

    /// Like `pointer(in:)`, but also over the Dock and the menu bar around `area`, which are part of `screen`.
    static func pointer(in area: CGRect, on screen: CGRect?) -> CGPoint? {
        point(NSEvent.mouseLocation, in: area, on: screen)
    }

    /// `location` in points from the top left of `area`. Nil when it is outside `screen`, or outside `area` if there is
    /// no `screen`. All count from the bottom left, as AppKit does.
    static func point(_ location: CGPoint, in area: CGRect, on screen: CGRect? = nil) -> CGPoint? {
        guard (screen ?? area).insetBy(dx: -1, dy: -1).contains(location) else { return nil }
        return CGPoint(x: location.x - area.minX, y: area.maxY - location.y)
    }

    /// True where a fast pointer sweeps the snow on the ground, on any screen.
    static var isPointerAtGround: Bool {
        NSScreen.screens.contains { screen in
            pointer(in: screen.visibleFrame, on: screen.frame).map {
                Snowfall.isSwept(at: $0, height: screen.visibleFrame.height)
            } ?? false
        }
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
