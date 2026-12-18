import Foundation

/// How far the garland has faded while the user holds the fade shortcut. It takes `duration` to go all the way, so
/// the charms don't blink out and back.
public struct GarlandFade: Equatable, Sendable {
    public static let duration = 0.2

    /// 0 shows the charms as usual, 1 is as faint as they get under the pointer.
    public private(set) var amount = 0.0

    public init() {}

    public mutating func advance(by seconds: Double, isHeld: Bool) {
        let step = max(seconds, 0) / Self.duration
        amount = isHeld ? min(1, amount + step) : max(0, amount - step)
    }
}
