import CoreGraphics
import Foundation

/// The way around the screen with round corners, clockwise from the middle of the bottom. Distances are in points.
struct ScreenLoop {
    let size: CGSize
    /// How far inside the screen it runs.
    let inset: CGFloat
    let radius: CGFloat

    /// A place on the loop. `heading` is the direction of the way in radians, where 0 goes right.
    struct Place {
        var point: CGPoint
        var heading: Double

        /// Moved toward the middle of the screen.
        func inward(_ distance: CGFloat) -> CGPoint {
            CGPoint(x: point.x - sin(heading) * distance, y: point.y + cos(heading) * distance)
        }
    }

    /// The straight parts, in the order of the way. The bottom is cut in two by the start.
    enum Side: CaseIterable { case bottomLeft, left, top, right, bottomRight }

    private var width: CGFloat { max(0, size.width - 2 * (inset + radius)) }
    private var height: CGFloat { max(0, size.height - 2 * (inset + radius)) }
    private var arc: CGFloat { radius * .pi / 2 }
    var length: CGFloat { 2 * (width + height) + 4 * arc }

    func length(of side: Side) -> CGFloat {
        switch side {
        case .bottomLeft, .bottomRight: width / 2
        case .left, .right: height
        case .top: width
        }
    }

    /// The distance at which a side begins.
    func start(of side: Side) -> CGFloat {
        switch side {
        case .bottomLeft: 0
        case .left: width / 2 + arc
        case .top: width / 2 + height + 2 * arc
        case .right: width * 1.5 + height + 3 * arc
        case .bottomRight: width * 1.5 + 2 * height + 4 * arc
        }
    }

    func place(at distance: CGFloat) -> Place {
        for (turn, side) in Side.allCases.enumerated() {
            let heading = .pi + Double(turn) * .pi / 2
            let along = distance - start(of: side)
            if along <= length(of: side) || side == .bottomRight {
                let from = corner(before: side)
                return Place(
                    point: CGPoint(x: from.x + cos(heading) * along, y: from.y + sin(heading) * along),
                    heading: heading)
            }
            let bend = along - length(of: side)
            guard bend < arc else { continue }
            let end = corner(before: side)
            let reach = length(of: side)
            let turned = Double(bend / arc) * .pi / 2
            // Around the center of the corner, which lies to the right of the way.
            let center = CGPoint(
                x: end.x + cos(heading) * reach - sin(heading) * radius,
                y: end.y + sin(heading) * reach + cos(heading) * radius)
            return Place(
                point: CGPoint(
                    x: center.x + sin(heading + turned) * radius, y: center.y - cos(heading + turned) * radius),
                heading: heading + turned)
        }
        return Place(point: CGPoint(x: size.width / 2, y: size.height - inset), heading: .pi)
    }

    /// Where a side begins on the screen.
    private func corner(before side: Side) -> CGPoint {
        let edge = inset + radius
        return switch side {
        case .bottomLeft: CGPoint(x: size.width / 2, y: size.height - inset)
        case .left: CGPoint(x: inset, y: size.height - edge)
        case .top: CGPoint(x: edge, y: inset)
        case .right: CGPoint(x: size.width - inset, y: edge)
        case .bottomRight: CGPoint(x: size.width - edge, y: size.height - inset)
        }
    }

    /// The distance at which the way passes a point near the edge of the screen.
    func distance(passing point: CGPoint) -> CGFloat {
        let gaps: [(side: Side, gap: CGFloat, along: CGFloat)] = [
            (.bottomLeft, point.x < size.width / 2 ? size.height - point.y : .infinity, size.width / 2 - point.x),
            (.left, point.x, size.height - inset - radius - point.y),
            (.top, point.y, point.x - inset - radius),
            (.right, size.width - point.x, point.y - inset - radius),
            (
                .bottomRight, point.x >= size.width / 2 ? size.height - point.y : .infinity,
                size.width - inset - radius - point.x
            ),
        ]
        guard let nearest = gaps.min(by: { $0.gap < $1.gap }) else { return 0 }
        return start(of: nearest.side) + min(max(nearest.along, 0), length(of: nearest.side))
    }
}
