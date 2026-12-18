import Foundation

/// How far the garland has faded while the user holds the fade shortcut. It takes `duration` to go all the way, so
/// the charms don't blink out and back.
public struct ShortcutFade: Equatable, Sendable {
    public static let duration = 0.2
    /// How see-through a charm gets, all the way faded or right under the pointer.
    public static let faintest = 0.16

    /// 0 shows the charms as usual, 1 makes them `faintest`.
    public private(set) var amount = 0.0

    /// What the fade leaves of a charm's opacity.
    public var opacity: Double { 1 - amount * (1 - Self.faintest) }

    public init() {}

    public mutating func advance(by seconds: Double, isFaded: Bool) {
        let step = max(seconds, 0) / Self.duration
        amount = isFaded ? min(1, amount + step) : max(0, amount - step)
    }
}
