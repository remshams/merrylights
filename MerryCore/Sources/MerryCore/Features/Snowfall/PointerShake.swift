import CoreGraphics

/// Recognizes a pointer that the user shakes like a snow globe: several fast turns left and right in a short time.
public struct PointerShake: Sendable {
    private static let window = 1.2
    private static let turnsNeeded = 6
    private static let shortestStroke: CGFloat = 60

    private var turns: [Double] = []
    private var strokeStart: CGFloat?
    private var last: CGFloat?
    private var direction: CGFloat = 0

    public init() {}

    /// Feeds one pointer position. Returns true once when a shake is complete.
    public mutating func move(to x: CGFloat, at time: Double) -> Bool {
        defer { last = x }
        guard let last, let start = strokeStart else {
            strokeStart = x
            return false
        }
        let step: CGFloat = x > last ? 1 : (x < last ? -1 : 0)
        guard step != 0, step != direction else { return false }
        if direction != 0, abs(last - start) >= Self.shortestStroke {
            turns.append(time)
        }
        direction = step
        strokeStart = last
        turns.removeAll { time - $0 > Self.window }
        guard turns.count >= Self.turnsNeeded else { return false }
        turns.removeAll()
        return true
    }
}
