import Foundation

/// What the presses of the fade shortcut mean. Holding it fades the garland. A second press soon after a release
/// locks the fade, like Caps Lock, and the next press unlocks it.
public struct FadeSwitch: Equatable, Sendable {
    /// The longest gap in seconds between a release and the next press that still counts as a double tap.
    public static let doubleTap = 0.3

    /// True between a press and its release.
    public private(set) var isHeld = false
    /// True after a double tap, until the next press.
    public private(set) var isLocked = false
    /// When the last press that may start a double tap was released.
    private var lastRelease: Double?
    /// False for a press that locked or unlocked, so its release can't start a double tap.
    private var pressMayStartDoubleTap = false

    public init() {}

    public var isFaded: Bool { isHeld || isLocked }

    /// `time` is in seconds on any clock that only moves forward.
    public mutating func press(at time: Double) {
        // macOS may repeat a press while the keys are down. Only the first one counts.
        guard !isHeld else { return }
        isHeld = true
        if isLocked {
            isLocked = false
            pressMayStartDoubleTap = false
        } else if let lastRelease, time - lastRelease <= Self.doubleTap {
            isLocked = true
            pressMayStartDoubleTap = false
        } else {
            pressMayStartDoubleTap = true
        }
        lastRelease = nil
    }

    public mutating func release(at time: Double) {
        guard isHeld else { return }
        isHeld = false
        if pressMayStartDoubleTap { lastRelease = time }
    }

    /// Ends a lock without a press, for example when the lights go off.
    public mutating func unlock() { isLocked = false }

    /// Carbon can miss a release, for example when the screen locks while the keys are down. Once the shortcut's
    /// modifier keys are up, a hold is over. A lock stays, and the lost release can't start a double tap.
    public mutating func noticeModifiers(areDown: Bool) {
        guard isHeld, !areDown else { return }
        isHeld = false
        lastRelease = nil
    }
}
