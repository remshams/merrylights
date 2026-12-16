import AppKit
import IOKit.pwr_mgt
import MerryCore
import ServiceManagement

/// Reads the state of the desktop. None of it needs a privacy permission.
enum Desktop {
    /// The open windows of all apps, front to back, in points from the top left of `area`.
    ///
    /// `area` is in AppKit coordinates, which count from the bottom left of the first screen.
    static func windows(in area: CGRect) -> [DesktopWindow] {
        guard let first = NSScreen.screens.first,
            let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[CFString: Any]]
        else { return [] }
        let origin = CGPoint(x: area.minX, y: first.frame.maxY - area.maxY)
        return list.compactMap { window in
            // Ordinary windows are on layer 0. Menus, the Dock and our own overlay are on others.
            guard window[kCGWindowLayer] as? Int == 0, let id = window[kCGWindowNumber] as? Int,
                (window[kCGWindowAlpha] as? Double ?? 0) > 0.1,
                let bounds = window[kCGWindowBounds] as? NSDictionary,
                let frame = CGRect(dictionaryRepresentation: bounds), frame.width > 100, frame.height > 60
            else { return nil }
            let local = frame.offsetBy(dx: -origin.x, dy: -origin.y)
            return local.intersects(CGRect(origin: .zero, size: area.size)) ? DesktopWindow(id: id, frame: local) : nil
        }
    }

    /// The pointer in points from the top left of `area`, or nil when it is on another screen.
    static func pointer(in area: CGRect) -> CGPoint? {
        let location = NSEvent.mouseLocation
        guard area.insetBy(dx: -1, dy: -1).contains(location) else { return nil }
        return CGPoint(x: location.x - area.minX, y: area.maxY - location.y)
    }

    /// Seconds since the last key press, click or pointer movement.
    static var idleSeconds: Double {
        guard let any = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: any)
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

/// The "open at login" entry in System Settings.
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func setEnabled(_ isEnabled: Bool) throws {
        if isEnabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }
}
