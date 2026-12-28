import MerryCore
import SwiftUI

/// Where the fuse lies, from its loose end next to the mouse, around the screen and into the box. It twists along the
/// garland. On a side without charms it hangs in swags of its own from pins, and on the bottom it lies on the ground.
///
/// All places are those of a show that runs left to right.
struct FuseRoute {
    /// The loose end stands up like a wick.
    static let wick: CGFloat = 54
    /// How far the fuse rises from the ground to the hole in the box.
    static let riser: CGFloat = 40
    private static let inset: CGFloat = 17
    private static let radius: CGFloat = 44
    private static let pinDistance: CGFloat = 170

    private let set: StageSet
    private let loop: ScreenLoop
    /// The distances on the loop where the fuse leaves the wick and where it reaches the box.
    private let start: CGFloat
    private let end: CGFloat
    private let decorated: Set<Garland.Side>

    init(_ set: StageSet, from: CGFloat, to box: CGFloat) {
        self.set = set
        loop = ScreenLoop(size: set.size, inset: Self.inset, radius: Self.radius)
        start = set.size.width / 2 - from
        end = loop.length - (box - set.size.width / 2)
        decorated = Set(
            (set.garland?.charms ?? []).compactMap { charm in
                guard case .side(let side) = charm.spot else { return nil }
                // The route runs left to right, also in a mirrored show.
                return switch side {
                case .left where set.isMirrored: .right
                case .right where set.isMirrored: .left
                default: side
                }
            })
    }

    /// From the tip of the wick to the hole in the box.
    var length: CGFloat { Self.wick + end - start + Self.riser }

    func point(at distance: CGFloat) -> CGPoint {
        if distance < Self.wick {
            let foot = hung(at: start)
            let rise = Self.wick - distance
            return CGPoint(x: foot.x + 10 * sin(rise / Self.wick * .pi), y: foot.y - rise)
        }
        let along = distance - Self.wick
        if along < end - start { return hung(at: start + along) }
        let rise = along - (end - start)
        let foot = hung(at: end)
        return CGPoint(x: foot.x + 12 * sin(min(1, rise / Self.riser) * .pi), y: foot.y - rise)
    }

    /// The piece of the fuse between two distances.
    func path(from: CGFloat, to: CGFloat) -> Path {
        guard to > from else { return Path() }
        let step: CGFloat = 7
        return Path { path in
            path.move(to: point(at: from))
            for distance in stride(from: from + step, to: to, by: step) { path.addLine(to: point(at: distance)) }
            path.addLine(to: point(at: to))
        }
    }

    /// How far the spark has to go until it passes a charm. The loop is a little shorter than the fuse with its swags, but
    /// nobody sees that.
    func distance(passing charm: CGPoint) -> CGFloat {
        min(max(loop.distance(passing: charm), start), end) - start + Self.wick
    }

    /// The pins of the sides without charms, as distances.
    var pins: [CGFloat] {
        [ScreenLoop.Side.left, .top, .right].filter { !isDecorated($0) }.flatMap { side in
            let count = Self.swags(on: loop.length(of: side))
            return (0...count).map { index in
                loop.start(of: side) + loop.length(of: side) * CGFloat(index) / CGFloat(count) - start + Self.wick
            }
        }
    }

    private static func swags(on length: CGFloat) -> Int { max(1, Int((length / pinDistance).rounded())) }

    private func isDecorated(_ side: ScreenLoop.Side) -> Bool {
        switch side {
        case .left: decorated.contains(.left)
        case .top: decorated.contains(.top)
        case .right: decorated.contains(.right)
        case .bottomLeft, .bottomRight: decorated.contains(.bottom)
        }
    }

    private func hung(at distance: CGFloat) -> CGPoint {
        let place = loop.place(at: distance)
        for side in ScreenLoop.Side.allCases {
            let along = distance - loop.start(of: side)
            let length = loop.length(of: side)
            guard along >= 0, along <= length else { continue }
            // Back to the plain way at the corners.
            let hold = min(1, min(along, length - along) / 40)
            return place.inward(hold * slack(on: side, along: along, length: length, at: place.point))
        }
        return place.point
    }

    /// How far the fuse hangs into the screen.
    private func slack(on side: ScreenLoop.Side, along: CGFloat, length: CGFloat, at point: CGPoint) -> CGFloat {
        let twist = 3.5 * sin(along / 7.5)
        switch side {
        case .bottomLeft, .bottomRight: return 2.5 * sin(along / 24)
        case .top where isDecorated(.top):
            return (set.garland?.topWireY(at: set.x(point.x)) ?? Self.inset) + 3 - Self.inset + twist
        case .left where isDecorated(side), .right where isDecorated(side): return twist
        case .left, .top, .right:
            let part = (along / length * CGFloat(Self.swags(on: length))).truncatingRemainder(dividingBy: 1)
            return (side == .top ? 22 : 9) * 4 * part * (1 - part)
        }
    }
}
