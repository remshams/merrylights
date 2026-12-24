import AppKit
import MerryCore

/// Reads what differs between Macs or changes while somebody works: the pointer, its button, the windows and Reduce
/// Motion. `HolidayRuntime` gets one and hands it on. Tests and snapshots get `Snapshots.idleDesktop`, or whoever works
/// on the Mac meanwhile changes the result.
struct DesktopReader {
    /// From the bottom left of the first screen, as AppKit counts.
    let pointer: @MainActor () -> CGPoint
    let isButtonPressed: @MainActor () -> Bool
    /// See `Desktop.windows`.
    let windows: @MainActor () -> [DesktopWindow]
    let reducesMotion: @MainActor () -> Bool

    static let live = DesktopReader(
        pointer: { NSEvent.mouseLocation }, isButtonPressed: { NSEvent.pressedMouseButtons != 0 },
        windows: Desktop.windows,
        reducesMotion: { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion })
}
