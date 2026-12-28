import SwiftUI

/// The box that the long fuse leads to, the spool that the fuse comes on, and the wheel in the box.
enum FuseCrate {
    static let width: CGFloat = 164
    static let height: CGFloat = 92
    /// The hole on the right side that the fuse goes into, from the middle of the bottom.
    static let hole = CGPoint(x: width / 2 + 1, y: -50)

    private static let wood = Color(hex: 0xC8412F)
    private static let trim = Color(hex: 0xF3C04B)
    private static let blue = Color(hex: 0x2D6BD8)

    /// The inside of the open box, behind whatever is in it. The box stands on the origin.
    static func drawInside(in context: GraphicsContext) {
        context.paint(.oval(0, -height + 2, width - 6, 26), Paint.ink, outline: 1.6)
    }

    /// `bulge` is how far it swells, from 0 to 1.
    static func drawFront(bulge: Double = 0, in context: GraphicsContext) {
        let half = width / 2
        let (side, up) = (34 * bulge, 20 * bulge)
        let front =
            bulge > 0
            ? Path { path in
                path.move(to: CGPoint(x: -half, y: 0))
                path.addQuadCurve(
                    to: CGPoint(x: -half, y: -height), control: CGPoint(x: -half - side * 2, y: -height / 2))
                path.addQuadCurve(to: CGPoint(x: half, y: -height), control: CGPoint(x: 0, y: -height - up * 2))
                path.addQuadCurve(to: CGPoint(x: half, y: 0), control: CGPoint(x: half + side * 2, y: -height / 2))
                path.closeSubpath()
            } : Path.box(-half, -height, width, height, round: 5)
        context.paint(front, wood, outline: 0)
        for y in [-height * 0.68, -height * 0.34] {
            context.ink(.line([(-half + 3, y), (half - 3, y)]), 1.4, Paint.wine.opacity(0.7))
        }
        for side in [-1.0, 1] {
            if bulge > 0 {
                let far = side * (half - 9 + 34 * bulge)
                context.tube(
                    .curve([(side * (half - 9), -8), (far, -height / 2), (side * (half - 9), -height + 8)]), 14, trim,
                    edge: 17)
            } else {
                context.paint(.box(side * (half - 9) - 8, -height, 16, height, round: 3), trim, outline: 1.4)
            }
            for y in [-height + 11, -11] { context.fill(.circle(side * (half - 9), y, 2.4), with: .color(Paint.crust)) }
        }
        context.ink(front, 2)
        // The label shows a burst, so nobody takes it for a present.
        var context = context
        context.translateBy(x: 0, y: -height / 2)
        context.scaleBy(x: 1 + 0.35 * bulge, y: 1 + 0.35 * bulge)
        context.translateBy(x: 0, y: height / 2)
        context.paint(.circle(0, -height / 2, 31), Paint.snow, outline: 1.6)
        for ray in 0..<10 {
            let angle = Double(ray) / 10 * 2 * .pi
            let color = ray.isMultiple(of: 2) ? Paint.cranberry : blue
            context.ink(
                .line([
                    (cos(angle) * 10, -height / 2 + sin(angle) * 10), (cos(angle) * 23, -height / 2 + sin(angle) * 23),
                ]), 4, color)
        }
        context.paint(.star(0, -height / 2, outer: 9, inner: 4), Paint.gold, outline: 1)
    }

    static func drawHole(in context: GraphicsContext) {
        context.paint(.oval(hole.x, hole.y, 11, 17), Paint.ink, outline: 1.6)
    }

    /// The lid lies on the origin.
    static func drawLid(in context: GraphicsContext) {
        let half = width / 2 + 8
        context.paint(.box(-half, -16, half * 2, 17, round: 4), wood.lighter(0.06), outline: 1.9)
        context.paint(.box(-13, -16, 26, 17), trim, outline: 1.4)
    }

    /// A tube for the sparks of a fountain. It stands on the origin.
    static func drawTube(in context: GraphicsContext, _ color: Color) {
        context.paint(.box(-12, -46, 24, 62, round: 3), color, outline: 1.8)
        for y in [-36.0, -22] { context.ink(.line([(-11, y), (11, y - 5)]), 4, Paint.gold) }
        context.paint(.oval(0, -46, 24, 8), Paint.ink, outline: 1.6)
    }

    /// A small rocket with a fuse on its side. It stands on the origin.
    static func drawRocket(hasFuse: Bool = true, in context: GraphicsContext) {
        if hasFuse { context.ink(.curve([(12, -22), (28, -28), (34, -48), (40, -62)]), 3) }
        context.paint(.box(-14, -66, 28, 82, round: 3), blue, outline: 1.8)
        for y in [-50.0, -32] { context.ink(.line([(-13, y), (13, y - 6)]), 5, Paint.snow) }
        context.paint(.blob([(-20, -64), (0, -104), (20, -64), (0, -61)]), wood, outline: 1.8)
    }

    // MARK: Spool

    static let spoolRadius: CGFloat = 40

    /// The wooden spool around the origin. `wound` is how much of the fuse is still on it, from 0 to 1.
    /// `blur` is how far its pattern runs together, as on the wheel.
    static func drawSpool(wound: Double, blur: Double, in context: GraphicsContext) {
        context.paint(.circle(0, 0, spoolRadius), Paint.cookie, outline: 1.9)
        context.ink(.circle(0, 0, spoolRadius - 4), 1.2, Paint.crust)
        var holes = context
        holes.opacity *= 1 - blur
        for hole in 0..<5 {
            let angle = Double(hole) / 5 * 2 * .pi
            holes.paint(.circle(cos(angle) * 23, sin(angle) * 23, 6), Paint.cocoa, outline: 1.2)
        }
        let coil = 13 + 20 * wound
        if wound > 0.03 {
            context.paint(.circle(0, 0, coil), Paint.snow, outline: 1.8)
            for ring in stride(from: 13.0, to: coil - 1, by: 6) {
                context.ink(.circle(0, 0, ring + 1), 3, Paint.cranberry.opacity(0.5 * blur))
                context.stroke(
                    .circle(0, 0, ring + 1), with: .color(Paint.cranberry.opacity(1 - blur)),
                    style: StrokeStyle(lineWidth: 3, dash: [7, 6]))
            }
        }
        context.paint(.circle(0, 0, 11), Paint.cookie.lighter(0.2), outline: 1.6)
        context.fill(.circle(0, 0, 4), with: .color(Paint.ink))
    }

    // MARK: Wheel

    static let wheelRadius: CGFloat = 126
    /// How far from the hub the feet of a runner are.
    static let wheelFloor = wheelRadius - 21

    /// The far side of the wheel with its spokes, around the origin. The runner is in front of it. `blur` is how far the
    /// spokes run together to an even haze, from 0 to 1. On a fast wheel they would flicker (ADR 0005).
    static func drawWheelBack(rotation: Double, blur: Double, in context: GraphicsContext) {
        var wheel = context
        wheel.rotate(by: .radians(rotation))
        let stained = Paint.amber.darker(0.15)
        let haze = Gradient(colors: [stained.opacity(0.8 * blur), stained.opacity(0.25 * blur)])
        wheel.fill(
            .circle(0, 0, wheelRadius - 8),
            with: .radialGradient(haze, center: .zero, startRadius: 0, endRadius: wheelRadius / 2))
        var spokes = wheel
        spokes.opacity *= 1 - blur
        for spoke in 0..<6 {
            let angle = Double(spoke) / 6 * 2 * .pi
            let end = CGPoint(x: cos(angle) * (wheelRadius - 6), y: sin(angle) * (wheelRadius - 6))
            spokes.tube(.line([(0, 0), (end.x, end.y)]), 5, stained, edge: 8.4)
        }
        wheel.paint(.circle(0, 0, 13), trim, outline: 1.8)
    }

    /// How many tubes drive the wheel.
    static let tubes = 3

    /// The rim with its tubes. `blur` is how far its stripes run together, from 0 to 1. On a fast wheel they would flicker
    /// (ADR 0005).
    static func drawWheelFront(rotation: Double, blur: Double, in context: GraphicsContext) {
        var wheel = context
        wheel.rotate(by: .radians(rotation))
        let rim = Path.circle(0, 0, wheelRadius - 8)
        wheel.ink(rim, 19)
        wheel.ink(rim, 15, trim)
        wheel.ink(rim, 15, Paint.cranberry.opacity(0.5 * blur))
        let circumference = 2 * .pi * (wheelRadius - 8)
        wheel.stroke(
            rim, with: .color(Paint.cranberry.opacity(1 - blur)),
            style: StrokeStyle(lineWidth: 15, dash: [circumference / 24, circumference / 24]))
        for jet in 0..<tubes {
            var tube = wheel
            tube.rotate(by: .radians(Double(jet) / Double(tubes) * 2 * .pi))
            tube.translateBy(x: wheelRadius - 6, y: 0)
            tube.paint(.box(-10, -24, 20, 44, round: 4), blue, outline: 1.8)
            tube.ink(.line([(-9, 2), (9, -4)]), 4, Paint.gold)
            tube.paint(.oval(0, -24, 20, 7), Paint.ink, outline: 1.4)
        }
    }
}
