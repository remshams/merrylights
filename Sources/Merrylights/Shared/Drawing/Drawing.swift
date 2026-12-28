import SwiftUI

/// The colors every picture in the app is painted with.
enum Paint {
    static let ink = Color(hex: 0x2A1A1F)
    static let cranberry = Color(hex: 0xD7263D)
    static let wine = Color(hex: 0x8E1027)
    static let pine = Color(hex: 0x1E8449)
    static let forest = Color(hex: 0x0C4A2B)
    static let gold = Color(hex: 0xFFC145)
    static let amber = Color(hex: 0xD9822B)
    static let ice = Color(hex: 0xCDEBFF)
    static let frost = Color(hex: 0x7FB8E6)
    static let snow = Color(hex: 0xFBFDFF)
    static let shade = Color(hex: 0xBCD3EA)
    static let skin = Color(hex: 0xFBD3B4)
    static let blush = Color(hex: 0xF29A8E)
    static let cookie = Color(hex: 0xC9803F)
    static let crust = Color(hex: 0x8F5425)
    static let fur = Color(hex: 0xA9713F)
    static let cocoa = Color(hex: 0x5C3420)
    static let pig = Color(hex: 0xF7A6B4)
    static let pigCheek = Color(hex: 0xEE7088)
    static let hoof = Color(hex: 0xB9566B)
    static let carrot = Color(hex: 0xFF8C2B)
    static let iron = Color(hex: 0x3B4252)
    static let warm = Color(hex: 0xFFE3A3)
    /// The orange of a lit electric candle.
    static let candleGlow = Color(hex: 0xFFB347)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    func lighter(_ amount: Double) -> Color { mix(with: .white, by: amount) }
    func darker(_ amount: Double) -> Color { mix(with: .black, by: amount) }
}

extension CGPoint {
    /// The point `amount` of the way from this one to `other`.
    func mixed(with other: CGPoint, by amount: CGFloat) -> CGPoint {
        CGPoint(x: x + (other.x - x) * amount, y: y + (other.y - y) * amount)
    }

    func moved(by way: CGPoint) -> CGPoint { CGPoint(x: x + way.x, y: y + way.y) }
}

/// Short names for paths. Pictures are drawn in a 64 by 64 box.
extension Path {
    static func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
    }

    static func oval(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - width / 2, y: y - height / 2, width: width, height: height))
    }

    static func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, round: CGFloat = 0) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: round)
    }

    static func polygon(_ points: [(CGFloat, CGFloat)]) -> Path {
        Path { path in
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            path.closeSubpath()
        }
    }

    static func line(_ points: [(CGFloat, CGFloat)]) -> Path {
        Path { $0.addLines(points.map { CGPoint(x: $0.0, y: $0.1) }) }
    }

    /// A soft closed shape through the points.
    static func blob(_ points: [(CGFloat, CGFloat)]) -> Path { smooth(points, closed: true) }

    /// A turned shape, like a part from a wood lathe: the profile of its right half, mirrored to the left.
    static func lathe(_ profile: [(CGFloat, CGFloat)]) -> Path {
        blob(profile + profile.reversed().map { (-$0.0, $0.1) })
    }

    /// A soft line through the points.
    static func curve(_ points: [(CGFloat, CGFloat)]) -> Path { smooth(points, closed: false) }

    /// A Catmull-Rom spline.
    private static func smooth(_ points: [(CGFloat, CGFloat)], closed: Bool) -> Path {
        guard points.count > 2 else { return line(points) }
        let count = points.count
        func point(_ index: Int) -> CGPoint {
            let wrapped = closed ? (index + count) % count : min(max(index, 0), count - 1)
            return CGPoint(x: points[wrapped].0, y: points[wrapped].1)
        }
        return Path { path in
            path.move(to: point(0))
            for index in 0..<(closed ? count : count - 1) {
                let (before, from, to, after) = (point(index - 1), point(index), point(index + 1), point(index + 2))
                path.addCurve(
                    to: to,
                    control1: CGPoint(x: from.x + (to.x - before.x) / 6, y: from.y + (to.y - before.y) / 6),
                    control2: CGPoint(x: to.x - (after.x - from.x) / 6, y: to.y - (after.y - from.y) / 6))
            }
            if closed { path.closeSubpath() }
        }
    }

    static func star(_ x: CGFloat, _ y: CGFloat, outer: CGFloat, inner: CGFloat, points: Int = 5) -> Path {
        polygon(
            (0..<points * 2).map { index in
                let angle = Double(index) * .pi / Double(points) - .pi / 2
                let radius = index.isMultiple(of: 2) ? outer : inner
                return (x + cos(angle) * radius, y + sin(angle) * radius)
            })
    }
}

extension GraphicsContext {
    /// Fills a shape from light at the top to dark at the bottom and draws its outline.
    func paint(_ path: Path, _ color: Color, outline: CGFloat = 1.5) {
        let box = path.boundingRect
        let shading: Shading =
            .linearGradient(
                Gradient(colors: [color.lighter(0.22), color, color.darker(0.2)]),
                startPoint: CGPoint(x: box.minX, y: box.minY), endPoint: CGPoint(x: box.maxX, y: box.maxY))
        fill(path, with: shading)
        if outline > 0 { ink(path, outline) }
    }

    func ink(_ path: Path, _ width: CGFloat = 1.5, _ color: Color = Paint.ink) {
        stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    /// A thick line with an outline, for limbs and pipes. `edge` is the width with the outline.
    func tube(_ path: Path, _ width: CGFloat, _ color: Color, edge: CGFloat) {
        ink(path, edge)
        ink(path, width, color)
    }

    /// A ball with light from the upper left.
    func ball(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ color: Color, outline: CGFloat = 1.5) {
        let path = Path.circle(x, y, radius)
        fill(
            path,
            with: .radialGradient(
                Gradient(colors: [color.lighter(0.55), color, color.darker(0.35)]),
                center: CGPoint(x: x - radius * 0.35, y: y - radius * 0.4), startRadius: 0, endRadius: radius * 1.5))
        if outline > 0 { ink(path, outline) }
    }

    /// A white reflection.
    func gloss(_ path: Path, _ strength: Double) { fill(path, with: .color(.white.opacity(strength))) }

    /// Two dot eyes, or closed happy ones.
    func eyes(
        _ x: CGFloat, _ y: CGFloat, apart: CGFloat, size: CGFloat, closedLeft: Bool = false,
        closedRight: Bool = false
    ) {
        for (side, isClosed) in [(-1.0, closedLeft), (1.0, closedRight)] {
            let center = x + side * apart / 2
            if isClosed {
                ink(
                    .curve([(center - size * 1.3, y + 0.6), (center, y - size * 0.7), (center + size * 1.3, y + 0.6)]),
                    1.5)
            } else {
                fill(.circle(center, y, size), with: .color(Paint.ink))
                fill(.circle(center - size * 0.3, y - size * 0.35, size * 0.35), with: .color(.white))
            }
        }
    }

    func smile(_ x: CGFloat, _ y: CGFloat, width: CGFloat, depth: CGFloat, line: CGFloat = 1.5) {
        ink(.curve([(x - width / 2, y), (x, y + depth), (x + width / 2, y)]), line)
    }

    /// A soft round light that brightens what is behind it.
    func glow(at center: CGPoint, radius: CGFloat, color: Color, strength: Double) {
        guard strength > 0.01 else { return }
        var light = self
        light.blendMode = .plusLighter
        light.fill(
            Path.circle(center.x, center.y, radius),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: color.opacity(0.75 * strength), location: 0),
                    .init(color: color.opacity(0.28 * strength), location: 0.35),
                    .init(color: color.opacity(0), location: 1),
                ]), center: center, startRadius: 0, endRadius: radius))
    }

    /// Draws in a 64 by 64 box of the given size around a center.
    func picture(
        at center: CGPoint, size: CGFloat, angle: Double = 0, mirrored: Bool = false,
        _ draw: (GraphicsContext) -> Void
    ) {
        var context = self
        context.translateBy(x: center.x, y: center.y)
        context.rotate(by: .radians(angle))
        context.scaleBy(x: size / 64 * (mirrored ? -1 : 1), y: size / 64)
        context.translateBy(x: -32, y: -32)
        draw(context)
    }
}
