import MerryCore
import SwiftUI

/// The figure that the cooled metal and its shadow show, drawn around the origin and about 80 wide.
struct FortuneFigure {
    var outline: Path
    /// Holes that let the light through.
    var holes = Path()
    /// Lines that let the light through.
    var lines = Path()
    /// What only the shadow has, once it lives.
    var extras = Path()

    /// The metal right after the splash, before anybody can tell what it is.
    static let splash = Path.blob([
        (-25, 3), (-30, -9), (-15, -16), (-12, -28), (0, -20), (12, -27), (17, -14), (31, -8), (24, 5), (28, 17),
        (9, 17), (1, 27), (-9, 17), (-24, 19),
    ])

    init(_ fortune: Fortune) {
        self =
            switch fortune {
            case .snail, .duck, .fish, .pig, .cat, .whale, .hedgehog: Self.animal(fortune)
            default: Self.thing(fortune)
            }
    }

    private init(_ outline: Path, holes: [Path] = [], lines: [Path] = [], extras: [Path] = []) {
        self.outline = outline
        self.holes = Self.joined(holes)
        self.lines = Self.joined(lines)
        self.extras = Self.joined(extras)
    }

    private static func joined(_ paths: [Path]) -> Path {
        Path { path in for part in paths { path.addPath(part) } }
    }

    // MARK: Animals

    private static func animal(_ fortune: Fortune) -> FortuneFigure {
        switch fortune {
        case .snail:
            FortuneFigure(
                .blob([
                    (-37, 25), (-24, 18), (-23, 4), (-20, -10), (-8, -21), (7, -20), (18, -9), (20, 5), (17, 14),
                    (24, 7), (25, -6), (21, -22), (24, -25), (28, -11), (32, -12), (37, -24), (40, -21), (36, -7),
                    (37, 6), (32, 20), (22, 26), (0, 26),
                ]),
                lines: [
                    .curve([(17, 14), (4, 18), (-11, 12), (-13, -2), (-3, -11), (8, -7), (9, 4), (0, 7), (-3, 1)])
                ])
        case .duck:
            FortuneFigure(
                .blob([
                    (-38, -8), (-27, 0), (-10, 0), (3, -4), (4, -14), (4, -25), (13, -33), (24, -30), (28, -21),
                    (40, -18), (37, -12), (27, -11), (23, -2), (28, 9), (21, 22), (3, 27), (-18, 24), (-32, 11),
                ]), holes: [.circle(17, -22, 2.4)], lines: [.curve([(-14, 6), (-4, 13), (8, 10), (12, 4)])],
                extras: [water])
        case .fish:
            FortuneFigure(
                .blob([
                    (-38, -20), (-26, -8), (-12, -16), (4, -23), (22, -16), (38, 0), (22, 15), (4, 20), (-12, 14),
                    (-26, 7), (-38, 20), (-32, 0),
                ]), holes: [.circle(24, -4, 2.8)], lines: [.curve([(12, -13), (8, 0), (12, 12)])],
                extras: [.circle(43, -14, 2), .circle(40, -23, 3), .circle(45, -33, 2.4)])
        case .pig:
            FortuneFigure(
                .blob([
                    (-38, -10), (-33, -7), (-26, -16), (-6, -21), (12, -19), (18, -28), (24, -18), (32, -10), (39, -8),
                    (39, 3), (30, 7), (22, 13), (21, 27), (11, 27), (9, 16), (-10, 16), (-13, 27), (-23, 27), (-25, 12),
                    (-32, 2),
                ]), holes: [.circle(25, -8, 2.2)])
        case .cat:
            FortuneFigure(
                .blob([
                    (-26, 27), (-30, 16), (-37, 2), (-32, -8), (-29, -4), (-31, 3), (-23, 11), (-14, -4), (-3, -10),
                    (-4, -21), (-2, -33), (5, -27), (14, -27), (21, -34), (24, -21), (20, -9), (18, 6), (21, 27),
                    (0, 27),
                ]), holes: [.oval(5, -19, 4, 5), .oval(15, -19, 4, 5)])
        case .whale:
            FortuneFigure(
                .blob([
                    (-41, -22), (-31, -19), (-23, -27), (-22, -15), (-27, -5), (-15, -4), (0, -14), (22, -15), (36, -4),
                    (38, 9), (28, 20), (4, 23), (-18, 17), (-30, 4), (-33, -10),
                ]), holes: [.circle(24, 1, 2.4)], lines: [.curve([(38, 8), (27, 13), (17, 10)])],
                extras: [
                    .curve([(13, -19), (13, -29), (6, -35), (0, -30)]),
                    .curve([(13, -19), (13, -29), (20, -35), (26, -30)]),
                ])
        default:
            FortuneFigure(
                .polygon(
                    (0...22).map { index in
                        let angle = .pi * (0.96 + Double(index) / 22 * 0.8)
                        let reach = index.isMultiple(of: 2) ? 30.0 : 37
                        return (-5 + reach * cos(angle), 13 + reach * sin(angle))
                    } + [
                        (22, -7), (30, 3), (39, 9), (38, 13), (30, 16), (22, 18), (22, 25), (13, 25), (12, 19),
                        (-14, 19), (-15, 25), (-24, 25), (-26, 18),
                    ]), holes: [.circle(24, 4, 2.2)], lines: [.curve([(12, -4), (7, 5), (11, 15)])])
        }
    }

    // MARK: Things

    private static let water = Path.curve([
        (-44, 22), (-33, 27), (-22, 22), (-11, 27), (0, 22), (11, 27), (22, 22), (33, 27), (44, 22),
    ])

    private static func thing(_ fortune: Fortune) -> FortuneFigure {
        switch fortune {
        case .ship:
            FortuneFigure(
                .polygon([
                    (-3, 9), (-3, 5), (-28, 5), (-3, -33), (-3, -37), (12, -33), (1, -29), (1, -26), (26, 5), (1, 5),
                    (1, 9), (37, 9), (27, 27), (-24, 27), (-35, 9),
                ]), extras: [water])
        case .heart:
            FortuneFigure(
                Path { path in
                    path.move(to: CGPoint(x: 0, y: 24))
                    path.addCurve(
                        to: CGPoint(x: 0, y: -18), control1: CGPoint(x: -56, y: -10),
                        control2: CGPoint(x: -25, y: -46))
                    path.addCurve(
                        to: CGPoint(x: 0, y: 24), control1: CGPoint(x: 25, y: -46), control2: CGPoint(x: 56, y: -10))
                },
                extras: [
                    .line([(-10, 12), (-11, 36), (-4, 37)]), .line([(10, 12), (9, 36), (16, 37)]),
                ])
        case .key:
            FortuneFigure(
                .polygon(
                    (0...20).map { index in
                        let angle = 0.42 + Double(index) / 20 * (2 * .pi - 0.84)
                        return (-22 + 17 * cos(angle), 17 * sin(angle))
                    } + [(40, -6), (40, 17), (33, 17), (33, 10), (27, 10), (27, 17), (20, 17), (20, 7)]),
                holes: [.circle(-23, 0, 8)])
        case .crown:
            FortuneFigure(
                .polygon([(-28, 24), (-36, -16), (-18, 0), (0, -28), (18, 0), (36, -16), (28, 24)]),
                holes: [.circle(0, 10, 4), .circle(-16, 12, 3), .circle(16, 12, 3)])
        case .star: FortuneFigure(.star(0, 2, outer: 36, inner: 16))
        case .moon: moon
        case .umbrella: umbrella
        case .teapot:
            FortuneFigure(
                .blob([
                    (0, -28), (5, -26), (4, -20), (16, -17), (23, -5), (30, -9), (34, -19), (42, -20), (36, -3),
                    (24, 11), (14, 23), (-14, 23), (-23, 13), (-36, 9), (-41, -5), (-33, -16), (-20, -13), (-14, -18),
                    (-4, -20), (-5, -26),
                ]), holes: [.oval(-29, -3, 9, 14)], lines: [.curve([(-15, -13), (0, -11), (17, -12)])],
                extras: [.curve([(41, -26), (45, -31), (39, -36), (43, -42)])])
        case .sock:
            FortuneFigure(
                .blob([
                    (-14, -34), (10, -34), (11, -10), (14, 3), (30, 13), (34, 24), (21, 31), (-2, 28), (-15, 16),
                    (-13, -10),
                ]), holes: [.circle(24, 21, 3.6)],
                lines: [.line([(-13, -24), (10, -24)]), .curve([(-14, 10), (-4, 14), (-2, 27)])])
        case .snowman: snowman
        case .horseshoe:
            FortuneFigure(
                .polygon(arc(0, -2, 33, from: 130, to: 410) + arc(0, -2, 18, from: 416, to: 124)),
                holes: arc(0, -2, 25.5, from: 145, to: 395, steps: 6).map { .circle($0.0, $0.1, 2.2) })
        case .lightBulb:
            FortuneFigure(
                .blob([
                    (0, -33), (-17, -26), (-24, -9), (-17, 7), (-10, 16), (-10, 28), (-5, 33), (5, 33), (10, 28),
                    (10, 16), (17, 7), (24, -9), (17, -26),
                ]),
                lines: [
                    .line([(-9, 20), (9, 20)]), .line([(-9, 26), (9, 26)]),
                    .line([(-4, 15), (-9, -7), (-4, -2), (0, -9), (4, -2), (9, -7), (4, 15)]),
                ],
                extras: zip(
                    arc(0, -9, 31, from: 160, to: 380, steps: 7), arc(0, -9, 39, from: 160, to: 380, steps: 7)
                ).map { .line([$0, $1]) })
        default:
            FortuneFigure(
                .blob([
                    (-33, 4), (-28, -14), (-8, -20), (10, -15), (25, -18), (35, -2), (28, 15), (10, 19), (-6, 24),
                    (-25, 19),
                ]),
                holes: [.oval(-14, -4, 4, 2.4), .oval(9, 6, 4, 2.4), .oval(18, -7, 4, 2.4)],
                extras: [.curve([(-7, -37), (-1, -43), (6, -38), (1, -32), (0, -28)]), .circle(0, -23.5, 0.6)])
        }
    }

    private static var moon: FortuneFigure {
        // A thin crescent with a nose and an eye that sleeps.
        let inner = arc(22, 0, 27.2, from: 264, to: 96)
        let nose: [(CGFloat, CGFloat)] = [(-6, -6), (4, 2), (-5, 5)]
        let (forehead, chin) = (inner.filter { $0.1 < -7 }, inner.filter { $0.1 > 6 })
        /// The z of a sleeper.
        func snore(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat) -> Path {
            .line([(x, y), (x + size, y), (x, y + size), (x + size, y + size)])
        }
        return FortuneFigure(
            .polygon(arc(0, 0, 33, from: 55, to: 305) + forehead + nose + chin),
            lines: [.curve([(-20, -8), (-15, -5), (-10, -8)]), .curve([(-13, 12), (-7, 13), (-3, 10)])],
            extras: [snore(16, -8, 7), snore(25, -20, 9), snore(35, -34, 11)])
    }

    private static var umbrella: FortuneFigure {
        FortuneFigure(
            Path { path in
                func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
                path.move(to: point(-38, 0))
                path.addCurve(to: point(-2, -33), control1: point(-35, -22), control2: point(-20, -33))
                path.addLine(to: point(0, -39))
                path.addLine(to: point(2, -33))
                path.addCurve(to: point(38, 0), control1: point(20, -33), control2: point(35, -22))
                path.addQuadCurve(to: point(20, -1), control: point(29, -9))
                path.addQuadCurve(to: point(2, -3), control: point(11, -10))
                path.addLine(to: point(2, 22))
                path.addCurve(to: point(-15, 22), control1: point(2, 36), control2: point(-15, 36))
                path.addLine(to: point(-11, 22))
                path.addCurve(to: point(-2, 22), control1: point(-11, 30), control2: point(-2, 30))
                path.addLine(to: point(-2, -3))
                path.addQuadCurve(to: point(-20, -1), control: point(-11, -10))
                path.addQuadCurve(to: point(-38, 0), control: point(-29, -9))
            }, lines: [.curve([(-20, -1), (-15, -20), (-2, -32)]), .curve([(20, -1), (15, -20), (2, -32)])])
    }

    private static var snowman: FortuneFigure {
        FortuneFigure(
            Path.circle(0, 15, 17).union(.circle(0, -10, 12)).union(.box(-9, -37, 18, 18)).union(
                .box(-15, -23, 30, 4)
            ).union(.polygon([(9, -14), (24, -9), (9, -6)])),
            holes: [
                .circle(1, -13, 1.7), .circle(8, -13, 1.7), .circle(3, 7, 1.7), .circle(4, 14, 1.7),
                .circle(3, 21, 1.7),
            ],
            extras: [
                .line([(-14, 8), (-30, -4), (-35, -3)]), .line([(-30, -4), (-31, -11)]),
                .line([(14, 8), (30, -2), (36, 0)]), .line([(30, -2), (32, -9)]),
            ])
    }

    /// Points on a circle, with the angles in degrees.
    private static func arc(
        _ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, from start: Double, to end: Double, steps: Int = 40
    ) -> [(CGFloat, CGFloat)] {
        (0..<steps).map { step in
            let angle = (start + (end - start) * Double(step) / Double(steps - 1)) * .pi / 180
            return (x + radius * cos(angle), y + radius * sin(angle))
        }
    }

    // MARK: Life

    /// The figure after `time` seconds of its life. `amount` fades the motion in and out.
    func moved(_ fortune: Fortune, time: Double, amount: Double) -> FortuneFigure {
        func moved(_ path: Path) -> Path {
            path.mapped { $0.mixed(with: Self.move($0, fortune, time), by: amount) }
        }
        var figure = self
        figure.outline = moved(outline)
        figure.holes = moved(holes)
        figure.lines = moved(lines)
        // The water stays level under the duck and the ship, and flows.
        figure.extras =
            fortune == .duck || fortune == .ship
            ? extras.mapped { CGPoint(x: $0.x, y: $0.y + 2 * sin($0.x / 9 + time * 2.2)) } : moved(extras)
        return figure
    }

    /// Where a point of the figure is at a moment. The potato has no plans.
    private static func move(_ point: CGPoint, _ fortune: Fortune, _ time: Double) -> CGPoint {
        let (x, y) = (point.x, point.y)
        switch fortune {
        case .snail:
            // It pulls itself together and stretches again. Its eyes look around.
            let eyes = x > 18 && y < -8 ? 4 * sin(time * 2.6) * (-8 - y) / 16 : 0
            return CGPoint(x: x * (1 + 0.07 * sin(time * 3)) + eyes - 5 + time * 1.3, y: y)
        case .duck: return turned(point, 0.09 * sin(time * 2.4), y: 20).lifted(1.5 * sin(time * 4.8))
        case .ship: return turned(point, 0.14 * sin(time * 1.9), y: 24).lifted(2 * sin(time * 2.5))
        case .heart:
            guard y > 25 else { return point.lifted(3 * abs(sin(time * 5))) }
            // Two feet that take turns.
            let step = sin(time * 5) * (x < 2 ? 1 : -1)
            return CGPoint(x: x + 7 * step, y: y - 4 * max(0, cos(time * 5) * (x < 2 ? 1 : -1)))
        case .key: return turned(point, 0.35 * sin(time * 2.2), x: -22)
        case .crown: return point.lifted(9 * abs(sin(time * 2.6)))
        case .fish: return CGPoint(x: x + 4 * sin(time), y: y + 5 * sin(x / 15 - time * 6) * (45 - x) / 80)
        case .pig:
            let leg = max(0, y - 14) / 13
            return CGPoint(x: x + 6 * leg * sin(time * 9) * (x < 0 ? 1 : -1), y: y - 2 * abs(sin(time * 9)))
        case .potato: return point
        case .cat:
            // Only its tail finds this interesting.
            return CGPoint(x: x + 5 * sin(time * 2.4 + y / 14) * max(0, min(1, (-22 - x) / 8)), y: y)
        case .star: return turned(point, 0.28 * sin(time * 1.8), y: 2)
        case .moon: return turned(point, 0.16 * sin(time * 1.5), y: 30)
        case .umbrella: return turned(point, 0.14 * sin(time * 1.7), y: 30).lifted(3 + 3 * sin(time * 2.3))
        case .teapot: return turned(point, 0.13 + 0.13 * sin(time * 1.8 - .pi / 2))
        case .sock:
            // The toes tap while it waits.
            return point.lifted(9 * max(0, sin(time * 5)) * max(0, min(1, (x - 4) / 28)))
        case .whale:
            let tail = max(0, (-12 - x) / 28)
            return point.lifted(6 * tail * sin(time * 2.6) + 2 * sin(time * 1.3))
        case .snowman:
            let melted = min(0.3, time * 0.06)
            return CGPoint(x: x * (1 + melted * 0.7), y: 32 - (32 - y) * (1 - melted))
        case .horseshoe: return turned(point, 0.3 * sin(time * 2.6), y: -34)
        case .hedgehog:
            // It scurries a little and stops to sniff.
            let runs = max(0, sin(time * 1.6))
            let foot = y > 21 ? 3 * sin(time * 16) * (x < 0 ? 1 : -1) * runs : 0
            return CGPoint(
                x: x + foot, y: y - (x > 26 ? 3 * (1 - runs) * sin(time * 9) : 0) - runs * abs(sin(time * 8)))
        case .lightBulb: return turned(point, 0.07 * sin(time * 2.1), y: 33)
        }
    }

    private static func turned(_ point: CGPoint, _ angle: Double, x: CGFloat = 0, y: CGFloat = 0) -> CGPoint {
        let (dx, dy) = (point.x - x, point.y - y)
        return CGPoint(x: x + dx * cos(angle) - dy * sin(angle), y: y + dx * sin(angle) + dy * cos(angle))
    }

    // MARK: Melting

    /// The splash on its way to this figure, from 0 to 1.
    func outline(melted way: Double) -> Path {
        if way >= 1 { return outline }
        let points = zip(Self.points(on: Self.splash), Self.points(on: outline)).map { $0.mixed(with: $1, by: way) }
        return .polygon(points.map { ($0.x, $0.y) })
    }

    /// Points at equal steps along the outline, from the one nearest to the top. So two outlines melt into each other
    /// without a twist.
    private static func points(on path: Path) -> [CGPoint] {
        let count = 90
        let all = (0..<count).compactMap { index in
            path.trimmedPath(from: 0, to: (Double(index) + 0.5) / Double(count)).currentPoint
        }
        func turn(_ point: CGPoint) -> Double { abs(atan2(point.x, -point.y)) }
        let first = all.indices.min { turn(all[$0]) < turn(all[$1]) } ?? 0
        return Array(all[first...] + all[..<first])
    }
}

extension CGPoint {
    fileprivate func lifted(_ height: CGFloat) -> CGPoint { CGPoint(x: x, y: y - height) }
}

extension Path {
    /// The same path with all of its points moved.
    fileprivate func mapped(_ move: (CGPoint) -> CGPoint) -> Path {
        var path = Path()
        forEach { element in
            switch element {
            case .move(let to): path.move(to: move(to))
            case .line(let to): path.addLine(to: move(to))
            case .quadCurve(let to, let control): path.addQuadCurve(to: move(to), control: move(control))
            case .curve(let to, let control1, let control2):
                path.addCurve(to: move(to), control1: move(control1), control2: move(control2))
            case .closeSubpath: path.closeSubpath()
            }
        }
        return path
    }
}
