import Foundation

/// How far the whole garland has faded, for the fade shortcut or the fade preview. It takes `duration` to go all the
/// way, so the charms don't blink out and back.
public struct ShortcutFade: Equatable, Sendable {
    public static let duration = 0.2

    /// 0 shows the charms as usual, 1 gives them the faded opacity.
    public private(set) var amount = 0.0

    /// What the fade leaves of a charm's opacity, where `faded` is the opacity all the way faded.
    public func opacity(faded: Double) -> Double { 1 - amount * (1 - faded) }

    /// `isFaded` starts all the way faded, for a garland that shows up faded and must not light up first.
    public init(isFaded: Bool = false) { amount = isFaded ? 1 : 0 }

    public mutating func advance(by seconds: Double, isFaded: Bool) {
        let step = max(seconds, 0) / Self.duration
        amount = isFaded ? min(1, amount + step) : max(0, amount - step)
    }
}
