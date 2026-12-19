import CoreGraphics

/// A bit of snow that is neither a falling flake nor part of a drift.
public struct SnowCrumb: Equatable, Sendable {
    public enum Kind: Sendable {
        /// Dry snow that drifts down and fades.
        case dust
        /// The faint cloud around it.
        case mist
        /// A ball of wet snow.
        case lump
        /// What splinters off a lump.
        case splinter
        /// A flake that just landed and sinks into the drift.
        case flake

        /// In points per second, squared.
        var gravity: Double {
            switch self {
            case .dust: 260
            case .mist: 18
            case .lump: 1300
            case .splinter: 800
            case .flake: 0
            }
        }

        /// How much the air slows it down, per second.
        var drag: Double {
            switch self {
            case .dust: 3.2
            case .mist: 2
            case .lump, .splinter, .flake: 0
            }
        }

        /// Falls fast and becomes part of the drift it lands on.
        var isHeavy: Bool { self == .lump || self == .splinter }
    }

    public let kind: Kind
    public internal(set) var position: CGPoint
    var velocity = CGVector.zero
    public let radius: CGFloat
    public internal(set) var angle = 0.0
    /// How fast it turns, in radians per second.
    var spin = 0.0
    var age = 0.0
    let lifetime: Double
    /// The window that a flake lies on, or that a heavy crumb came off and falls past.
    var window: Int?
    /// Gives each lump a shape of its own.
    public var seed = 0

    /// 1 when it appears, close to 0 just before it is gone.
    public var left: Double { 1 - age / lifetime }

    mutating func advance(by seconds: Double, wind: Double) {
        age += seconds
        velocity.dy += kind.gravity * seconds
        let slowed = exp(-kind.drag * seconds)
        // Only what the air slows down goes with the wind.
        let wind = kind.drag > 0 ? wind * 0.6 : 0
        velocity = CGVector(dx: wind + (velocity.dx - wind) * slowed, dy: velocity.dy * slowed)
        position.x += velocity.dx * seconds
        position.y += velocity.dy * seconds
        angle += spin * seconds
    }
}
