import SwiftUI

/// The rocket that doesn't want to, with the bottle it stands in.
enum DudRocket {
    static let bottleHeight: CGFloat = 88
    /// How far the nozzle is above the ground when the rocket stands in the bottle.
    static let nozzleHeight: CGFloat = bottleHeight + 42
    static let length: CGFloat = 150

    /// Where the loose end of the fuse is, measured from the nozzle.
    static var fuseEnd: CGPoint { fuse(0) }

    /// A place on the fuse, from its loose end at 0 to the nozzle at 1.
    static func fuse(_ way: Double) -> CGPoint {
        CGPoint(x: -58 * (1 - way), y: 26 * sin(way * .pi) - 8 * (1 - way))
    }

    /// The rocket points up, with its nozzle at the origin. `burnt` is how much of the fuse is gone. For `wilt` see
    /// `drawTip`.
    static func draw(burnt: Double, wilt: Double, in context: GraphicsContext) {
        context.tube(.line([(0, -10), (0, 96)]), 5, Paint.cookie, edge: 8.4)
        if burnt < 1 {
            let points = stride(from: burnt, through: 1, by: 0.05).map { way -> (CGFloat, CGFloat) in
                let spot = fuse(way)
                return (spot.x, spot.y)
            }
            context.tube(.line(points + [(0, 0)]), 3.6, Paint.shade, edge: 6.6)
        }
        for side in [-1.0, 1] {
            context.paint(
                .blob([(side * 19, -42), (side * 38, -10), (side * 36, 8), (side * 19, -4)]), Paint.gold, outline: 1.7)
        }
        let body = Path.box(-23, -104, 46, 104, round: 4)
        context.paint(body, Color(hex: 0x2D6BD8), outline: 0)
        context.fill(.box(-23, -104, 46, 13), with: .color(Paint.gold))
        context.fill(.box(-23, -13, 46, 13), with: .color(Paint.gold))
        context.gloss(.box(-17, -88, 6, 72, round: 3), 0.35)
        context.ink(body, 1.9)
        context.paint(.circle(0, -52, 20), Paint.snow, outline: 1.5)
        fish(in: context)
        var tip = context
        tip.translateBy(x: 0, y: -103)
        drawTip(wilt: wilt, in: tip)
    }

    /// The tip of the rocket on the origin. `wilt` is how far it bends over to the right, in radians.
    static func drawTip(wilt: Double, in context: GraphicsContext) {
        let steps = 8
        var spine = [CGPoint.zero]
        for step in 1...steps {
            // Most of the bend is in the soft upper half.
            let angle = wilt * pow(Double(step) / Double(steps), 0.8)
            let last = spine[step - 1]
            spine.append(CGPoint(x: last.x + sin(angle) * 6.4, y: last.y - cos(angle) * 6.4))
        }
        func side(_ side: CGFloat) -> [(CGFloat, CGFloat)] {
            spine.indices.map { step in
                let part = Double(step) / Double(steps)
                let angle = wilt * pow(part, 0.8)
                let half = side * 27 * (1 - pow(part, 1.25))
                return (spine[step].x + cos(angle) * half, spine[step].y + sin(angle) * half)
            }
        }
        context.paint(.polygon(side(-1) + side(1).reversed()), Paint.cranberry, outline: 1.9)
        context.paint(.box(-28, -4, 56, 9, round: 4), Paint.gold, outline: 1.6)
        context.gloss(.blob([(-15, -9), (-8, -20), (-6, -18), (-10, -8)]), 0.4)
    }

    /// The star that is in a dud, around the origin. It is a little singed and doesn't know what it did wrong. `turn` is
    /// where it looks: 0 at you, 1 to the right.
    static func drawStar(turn: Double = 0, in context: GraphicsContext) {
        let star = Path.star(0, 0, outer: 30, inner: 16)
        context.paint(star, Color(hex: 0xA6E3FF), outline: 0)
        var inside = context
        inside.clip(to: star)
        inside.fill(.circle(3, -31, 13), with: .color(Paint.iron))
        context.ink(star, 2)
        let look = 4 * turn
        for side in [-1.0, 1] {
            let x = side * 6 + look
            context.fill(.circle(x, -1, 4.6), with: .color(.white))
            context.ink(.circle(x, -1, 4.6), 1.2)
            context.fill(.circle(x + 1.5 * turn, -0.4, 2.2), with: .color(Paint.ink))
            context.ink(.line([(x + side * 5, -6.5), (x - side * 2.5, -9.5)]), 1.6)
        }
        context.ink(.curve([(look - 4, 10), (look, 7.4), (look + 4, 10)]), 1.7)
    }

    /// What the rocket shows when it bursts.
    private static func fish(in context: GraphicsContext) {
        let shape = Path.blob([(13, -52), (5, -60), (-5, -57), (-9, -52), (-5, -47), (5, -44)])
        context.paint(.polygon([(-7, -52), (-15, -59), (-15, -45)]), Paint.carrot, outline: 1.3)
        context.paint(shape, Paint.carrot, outline: 1.4)
        context.fill(.circle(7, -54, 1.8), with: .color(Paint.ink))
    }

    /// The bottle stands on the origin.
    static func drawBottle(in context: GraphicsContext) {
        let glass = Color(hex: 0x3E8E5A)
        let shape = Path { path in
            path.move(to: CGPoint(x: -23, y: 0))
            path.addLine(to: CGPoint(x: -23, y: -42))
            path.addCurve(
                to: CGPoint(x: -9, y: -70), control1: CGPoint(x: -23, y: -56), control2: CGPoint(x: -10, y: -56))
            path.addLine(to: CGPoint(x: -9, y: -bottleHeight))
            path.addLine(to: CGPoint(x: 9, y: -bottleHeight))
            path.addLine(to: CGPoint(x: 9, y: -70))
            path.addCurve(
                to: CGPoint(x: 23, y: -42), control1: CGPoint(x: 10, y: -56), control2: CGPoint(x: 23, y: -56))
            path.addLine(to: CGPoint(x: 23, y: 0))
            path.closeSubpath()
        }
        context.paint(shape, glass, outline: 1.9)
        context.paint(.box(-22, -36, 44, 22), Paint.warm, outline: 1.2)
        context.gloss(.box(-17, -46, 4, 8, round: 2), 0.5)
        context.paint(.box(-12, -bottleHeight - 2, 24, 8, round: 3), glass.lighter(0.15), outline: 1.6)
    }
}
