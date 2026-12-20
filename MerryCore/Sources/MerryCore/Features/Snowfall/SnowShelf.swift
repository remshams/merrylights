import Foundation

/// The snow of windows on other Spaces. macOS doesn't list them, so it waits here until they are back.
struct SnowShelf: Sendable {
    private struct Kept {
        let drift: SnowDrift
        /// How much of the snow hasn't melted since.
        var share = 1.0
        /// How high the snow is that fell since.
        var fallen = 0.0
    }

    /// Nobody learns when a window on another Space closes, so the oldest snow makes room.
    static let most = 50
    /// How fast snow piles up on a window at an amount of 1, in points per second. Flakes do it on the windows that
    /// show, and a test compares the two.
    private static let pace = 0.022

    /// Oldest first.
    private var kept: [Kept] = []

    func holds(_ window: Int) -> Bool { kept.contains { $0.drift.ledge.window == window } }

    mutating func keep(_ drift: SnowDrift) {
        kept = kept.suffix(Self.most - 1) + [Kept(drift: drift)]
    }

    /// Hands out the snow of a window that is back, with what fell since.
    mutating func take(for ledge: SnowLedge) -> SnowDrift? {
        guard let index = kept.firstIndex(where: { $0.drift.ledge.window == ledge.window }) else { return nil }
        let found = kept.remove(at: index)
        var drift = found.drift
        // The place it comes back to is no movement of the window.
        drift.motion = WindowMotion()
        drift.fit(ledge)
        drift.melt(by: found.share)
        drift.pile(found.fallen)
        return drift
    }

    /// `factor` is the share of the snow that doesn't melt in this step.
    mutating func advance(by seconds: Double, weather: Weather, melting factor: Double) {
        // Calm snow falls only at the sides of the screen.
        let fallen = weather.settles && !weather.isCalm ? weather.amount * Self.pace * seconds : 0
        for index in kept.indices {
            kept[index].share *= factor
            kept[index].fallen = kept[index].fallen * factor + fallen
        }
    }
}
