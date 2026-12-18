import CoreGraphics

/// The sides of the garland that make room for the pointer. While the pointer is over a side, every charm of it turns
/// half see-through, so the tabs and buttons under the whole row show. A corner charm belongs to both of its sides.
/// The opacity changes gradually, and a side stays faded for a moment after the pointer leaves, so it never comes and
/// goes twice a second (ADR 0005).
public struct SideFade: Equatable, Sendable {
    /// How far from the edge of the screen a side reaches, in charm sizes. It holds every charm `GarlandLayout` hangs
    /// on the side. The charms of the top end a little above it, after the sag of the wire.
    static let depth: CGFloat = 1.5
    /// The opacity of every charm of a faded side.
    static let faded = 0.5
    /// How long a side stays faded after the pointer leaves it, in seconds. More than half a second, so a pointer that
    /// moves back and forth across the edge of a side can't make it dip twice a second.
    static let linger = 0.6
    /// How many seconds the opacity takes to change by 1.
    static let transition = 0.5

    private var opacities: [Garland.Side: Double] = [:]
    private var secondsAway: [Garland.Side: Double] = [:]

    public init() {}

    /// Moves the opacity of each side toward what the pointer asks of it. `pointer` uses the points of the garland's
    /// screen from its top left, and is nil when it is elsewhere.
    public mutating func advance(by seconds: Double, pointer: CGPoint?, size: CGSize, charmSize: CGFloat) {
        for side in Garland.Side.allCases {
            let isOver = pointer.map { Self.reaches(side, pointer: $0, size: size, charmSize: charmSize) } ?? false
            let away = isOver ? 0 : secondsAway[side, default: .infinity] + seconds
            secondsAway[side] = away
            let target = away < Self.linger ? Self.faded : 1
            let opacity = opacities[side, default: 1]
            let step = seconds / Self.transition
            opacities[side] = opacity < target ? min(opacity + step, target) : max(opacity - step, target)
        }
    }

    /// The opacity of the charms at a spot. A corner is as faded as the more faded of its two sides.
    public func opacity(of spot: Garland.Spot) -> Double {
        switch spot {
        case .side(let side):
            return opacities[side, default: 1]
        case .corner(let corner):
            let (horizontal, vertical) = Self.sides(of: corner)
            return min(opacities[horizontal, default: 1], opacities[vertical, default: 1])
        }
    }

    /// True when the pointer is within `depth` of the edge that holds the side.
    static func reaches(_ side: Garland.Side, pointer: CGPoint, size: CGSize, charmSize: CGFloat) -> Bool {
        let reach = charmSize * depth
        return switch side {
        case .top: pointer.y < reach
        case .bottom: pointer.y > size.height - reach
        case .left: pointer.x < reach
        case .right: pointer.x > size.width - reach
        }
    }

    private static func sides(of corner: Garland.Corner) -> (Garland.Side, Garland.Side) {
        switch corner {
        case .topLeft: (.top, .left)
        case .topRight: (.top, .right)
        case .bottomRight: (.bottom, .right)
        case .bottomLeft: (.bottom, .left)
        }
    }
}
