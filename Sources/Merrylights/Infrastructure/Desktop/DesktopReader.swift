import AppKit
import MerryCore

/// Reads what changes while somebody works on the Mac: the pointer, its button and the windows. `HolidayRuntime` gets one
/// and hands it on. Tests and snapshots get `Snapshots.idleDesktop`, or whoever works on the Mac meanwhile changes the result.
struct DesktopReader {
    /// From the bottom left of the first screen, as AppKit counts.
    let pointer: @MainActor () -> CGPoint
    let isButtonPressed: @MainActor () -> Bool
    /// See `Desktop.windows`.
    let windows: @MainActor () -> [DesktopWindow]

    static let live = DesktopReader(
        pointer: { NSEvent.mouseLocation }, isButtonPressed: { NSEvent.pressedMouseButtons != 0 },
        windows: Desktop.windows)
}
