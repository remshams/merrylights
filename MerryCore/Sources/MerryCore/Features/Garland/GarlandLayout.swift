import CoreGraphics

/// A charm at its place on a screen. Points use a top-left origin.
public struct HungCharm: Equatable, Sendable {
    public let charm: Charm
    public let spot: Garland.Spot
    /// Where the charm is attached: on the wire for hanging charms, on the ground for the bottom side.
    public let anchor: CGPoint
    /// The direction from the anchor to the charm's body in radians. 0 hangs down, π stands up.
    public let hangAngle: Double
    /// Upright charms draw without rotation, whatever side they are on.
    public var isUpright: Bool { !charm.isLight }
    /// Which color variant to draw.
    public let variant: Int
    /// The position around the screen, clockwise from the top left corner. Twinkle patterns count with it.
    public let order: Int

    /// Only charms on the top wire dangle freely.
    public var dangles: Bool { spot == .side(.top) }

    public func center(size: CGFloat, swing: Double = 0) -> CGPoint {
        let angle = hangAngle + swing
        return CGPoint(x: anchor.x - sin(angle) * size / 2, y: anchor.y + cos(angle) * size / 2)
    }
}

/// Places a garland on a screen.
public struct GarlandLayout: Equatable, Sendable {
    /// The center-to-center distance of two charms in charm sizes.
    static let pitch = 1.45
    /// Charms between two pins of the top wire, which sags in between.
    static let charmsPerSwag = 4.0
    /// The gap in charm sizes between the screen edge and the wire.
    static let inset = 0.12

    public let charmSize: CGFloat
    public let charms: [HungCharm]
    /// The wire as polylines: the top swag and one line per side that holds lights.
    public let wires: [[CGPoint]]
    private let margin: CGFloat
    /// The distance between two charms on top, or nil when nothing hangs there.
    private let topStep: CGFloat?

    public init(garland: Garland, size: CGSize, charmSize: CGFloat) {
        self.charmSize = charmSize
        let margin = charmSize * Self.inset
        self.margin = margin
        topStep =
            garland.pattern(on: .top).isEmpty ? nil : Self.spacing(length: size.width, charmSize: charmSize)?.step
        var placed: [(charm: Charm, spot: Garland.Spot, anchor: CGPoint, angle: Double, variant: Int)] = []

        func corner(_ corner: Garland.Corner) {
            guard let charm = garland.charm(in: corner) else { return }
            let isLeft = corner == .topLeft || corner == .bottomLeft
            let isTop = corner == .topLeft || corner == .topRight
            let x = isLeft ? margin + charmSize / 2 : size.width - margin - charmSize / 2
            let anchor = CGPoint(x: x, y: isTop ? margin : size.height)
            placed.append((charm, .corner(corner), anchor, isTop ? 0 : .pi, 0))
        }

        func side(_ side: Garland.Side, clockwise: Bool) {
            let pattern = garland.pattern(on: side)
            guard !pattern.isEmpty else { return }
            let length = side.isHorizontal ? size.width : size.height
            guard let (count, step) = Self.spacing(length: length, charmSize: charmSize) else { return }
            let reserved = charmSize * (1 + Self.inset)
            var seen: [Charm: Int] = [:]
            var row: [(Charm, Garland.Spot, CGPoint, Double, Int)] = []
            for index in 0..<count {
                let charm = pattern[index % pattern.count]
                let variant = seen[charm, default: 0]
                seen[charm] = variant + 1
                let along = reserved + step * (CGFloat(index) + 0.5)
                let place = Self.place(side, along: along, size: size, margin: margin, charm: charm, step: step)
                row.append((charm, .side(side), place.anchor, place.angle, variant))
            }
            placed.append(contentsOf: clockwise ? row : row.reversed())
        }

        corner(.topLeft)
        side(.top, clockwise: true)
        corner(.topRight)
        side(.right, clockwise: true)
        corner(.bottomRight)
        side(.bottom, clockwise: false)
        corner(.bottomLeft)
        side(.left, clockwise: false)

        charms = placed.enumerated().map { order, item in
            HungCharm(
                charm: item.charm, spot: item.spot, anchor: item.anchor, hangAngle: item.angle, variant: item.variant,
                order: order)
        }
        wires = Self.wires(garland: garland, size: size, charmSize: charmSize, margin: margin)
    }

    /// How far below the top edge the top wire hangs at a horizontal position, or nil when nothing hangs on top.
    public func topWireY(at x: CGFloat) -> CGFloat? {
        topStep.map { Self.wireY(at: x, step: $0, margin: margin) }
    }

    /// How many charms fit between the corners of a side, and how far apart they hang. Nil when none fits.
    private static func spacing(length: CGFloat, charmSize: CGFloat) -> (count: Int, step: CGFloat)? {
        let available = length - 2 * charmSize * (1 + inset)
        let count = Int(available / (charmSize * pitch))
        return count > 0 ? (count, available / CGFloat(count)) : nil
    }

    private static func place(
        _ side: Garland.Side, along: CGFloat, size: CGSize, margin: CGFloat, charm: Charm, step: CGFloat
    ) -> (anchor: CGPoint, angle: Double) {
        switch side {
        case .top:
            return (CGPoint(x: along, y: wireY(at: along, step: step, margin: margin)), 0)
        case .bottom:
            return (CGPoint(x: along, y: size.height), .pi)
        case .left:
            return (CGPoint(x: charm.isLight ? margin / 2 : margin, y: along), -.pi / 2)
        case .right:
            return (CGPoint(x: size.width - (charm.isLight ? margin / 2 : margin), y: along), .pi / 2)
        }
    }

    /// The height of the top wire. It hangs `margin` below the edge at its pins, and each swag between two pins sags
    /// as a parabola twice as deep.
    private static func wireY(at x: CGFloat, step: CGFloat, margin: CGFloat) -> CGFloat {
        let swag = step * charmsPerSwag
        let phase = (x / swag).truncatingRemainder(dividingBy: 1)
        let depth = margin * 2
        return margin + 4 * depth * phase * (1 - phase)
    }

    private static func wires(
        garland: Garland, size: CGSize, charmSize: CGFloat, margin: CGFloat
    ) -> [[CGPoint]] {
        var wires: [[CGPoint]] = []
        if !garland.pattern(on: .top).isEmpty, let (_, step) = spacing(length: size.width, charmSize: charmSize) {
            let points = stride(from: 0, through: size.width, by: 6).map { x in
                CGPoint(x: x, y: wireY(at: x, step: step, margin: margin))
            }
            wires.append(points)
        }
        for side in [Garland.Side.left, .right] where garland.pattern(on: side).contains(where: \.isLight) {
            let x = side == .left ? margin / 2 : size.width - margin / 2
            wires.append([CGPoint(x: x, y: 0), CGPoint(x: x, y: size.height)])
        }
        if garland.pattern(on: .bottom).contains(where: \.isLight) {
            wires.append([CGPoint(x: 0, y: size.height - 1), CGPoint(x: size.width, y: size.height - 1)])
        }
        return wires
    }
}
