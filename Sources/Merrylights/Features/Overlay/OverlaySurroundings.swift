import AppKit
import MerryCore

/// What the overlay reads from the Mac besides the settings. A test hands in one of its own, or whoever works on the Mac
/// meanwhile changes the result.
struct OverlaySurroundings {
    /// From the bottom left of the first screen, as AppKit counts.
    var pointer: @MainActor () -> CGPoint
    var isButtonPressed: @MainActor () -> Bool
    /// See `Desktop.windows`.
    var windows: @MainActor () -> [DesktopWindow]

    static let real = OverlaySurroundings(
        pointer: { NSEvent.mouseLocation }, isButtonPressed: { NSEvent.pressedMouseButtons != 0 },
        windows: Desktop.windows)
}
