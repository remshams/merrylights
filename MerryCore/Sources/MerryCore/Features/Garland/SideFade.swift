import CoreGraphics

/// The sides of the garland that make room for the pointer. While the pointer is over a side, every charm of it fades
/// to the faded opacity, so the tabs and buttons under the whole row show. A corner charm belongs to both of its sides.
/// The opacity changes gradually, and a side stays faded for a moment after the pointer leaves, so it never comes and
/// goes twice a second (ADR 0005).
public struct SideFade: Equatable, Sendable {
    /// How far from the edge of the screen a side reaches, in charm sizes. It holds every charm `GarlandLayout` hangs
    /// on the side. The charms of the top end a little above it, after the sag of the wire.
    static let depth: CGFloat = 1.5
    /// How long a side or corner stays faded after the pointer leaves it, in seconds. Longer than one flash at
    /// `Twinkle.fastestFlashesPerSecond`, so a pointer that moves back and forth across the edge of a side can't make
    /// it dip faster.
    static let linger = 0.6
    /// How many seconds the opacity takes to change by 1.
    static let transition = 0.5

    /// Each side and each corner fades on its own clock. A corner that only followed the fainter of its sides could
    /// dip twice in a moment, when one side comes back while the other is still fading.
    ///
    /// Only the spots that fade or linger are here. `opacity(of:)` runs for every charm in every frame, so it must be
    /// cheap while the pointer is elsewhere, which is nearly always.
    private var fades: [Garland.Spot: Fade] = [:]

    private struct Fade: Equatable {
        var opacity = 1.0
        var secondsAway = 0.0
    }

    private static let spots =
        Garland.Side.allCases.map(Garland.Spot.side) + Garland.Corner.allCases.map(Garland.Spot.corner)

    public init() {}

    /// Moves the opacity of each spot toward what the pointer asks of it, down to `faded`. `pointer` uses the points of
    /// the garland's screen from its top left, and is nil when it is elsewhere.
    public mutating func advance(
        by seconds: Double, pointer: CGPoint?, size: CGSize, charmSize: CGFloat, faded: Double
    ) {
        let step = seconds / Self.transition
        for spot in Self.spots {
            let isOver = pointer.map { Self.reaches(spot, pointer: $0, size: size, charmSize: charmSize) } ?? false
            guard var fade = fades[spot] ?? (isOver ? Fade() : nil) else { continue }
            fade.secondsAway = isOver ? 0 : fade.secondsAway + seconds
            let target = fade.secondsAway < Self.linger ? faded : 1
            fade.opacity =
                fade.opacity < target ? min(fade.opacity + step, target) : max(fade.opacity - step, target)
            let isDone = fade.secondsAway >= Self.linger && fade.opacity == 1
            fades[spot] = isDone ? nil : fade
        }
    }

    /// The opacity of the charms at a spot. A corner fades while the pointer is over either of its sides.
    public func opacity(of spot: Garland.Spot) -> Double { fades[spot]?.opacity ?? 1 }

    private static func reaches(_ spot: Garland.Spot, pointer: CGPoint, size: CGSize, charmSize: CGFloat) -> Bool {
        switch spot {
        case .side(let side): reaches(side, pointer: pointer, size: size, charmSize: charmSize)
        case .corner(let corner):
            reaches(corner.sides.horizontal, pointer: pointer, size: size, charmSize: charmSize)
                || reaches(corner.sides.vertical, pointer: pointer, size: size, charmSize: charmSize)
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
}
