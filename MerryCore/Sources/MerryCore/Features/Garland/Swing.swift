import Foundation

/// A charm's motion on its hook: a damped pendulum that the wind and the pointer push.
public struct Swing: Equatable, Sendable {
    private static let stiffness = 26.0
    private static let damping = 1.6
    private static let limit = 1.1

    public private(set) var angle = 0.0
    private var velocity = 0.0

    public init() {}

    public var isResting: Bool { abs(angle) < 0.002 && abs(velocity) < 0.002 }

    /// Pushes the charm, for example when the pointer brushes past it. Positive goes left, as the angle does.
    public mutating func push(_ impulse: Double) {
        velocity = min(max(velocity + impulse, -9), 9)
    }

    public mutating func advance(by seconds: Double, wind: Double) {
        // Small fixed steps keep the spring stable when a frame arrives late.
        var remaining = min(seconds, 0.25)
        while remaining > 0 {
            let step = min(remaining, 1.0 / 120)
            velocity += (wind - Self.stiffness * sin(angle) - Self.damping * velocity) * step
            angle += velocity * step
            if abs(angle) > Self.limit {
                angle = angle > 0 ? Self.limit : -Self.limit
                velocity *= -0.3
            }
            remaining -= step
        }
    }
}
