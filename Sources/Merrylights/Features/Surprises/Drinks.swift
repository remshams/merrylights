import SwiftUI

/// What the butler serves. Everything stands on the origin.
enum Drinks {
    static let sparkling = Paint.gold.lighter(0.15)

    static func plate(in context: GraphicsContext) {
        context.paint(.oval(0, 2, 104, 13), Paint.shade, outline: 1.6)
        context.fill(.oval(0, 0.5, 86, 7), with: .color(Paint.snow))
    }

    /// Where a hand holds a glass, above its foot.
    static let grip: CGFloat = 15

    /// How high the rim of a glass is.
    static let rim: CGFloat = 48
    /// Where the glasses stand on the plate.
    static let slots: [CGFloat] = [-30, 0, 30]

    static func glass(full: Double = 1, in context: GraphicsContext) {
        context.paint(.oval(0, -2, 20, 5), Paint.ice, outline: 1.2)
        context.paint(.box(-1.5, -20, 3, 18), Paint.ice, outline: 1)
        let bowl = Path { path in
            path.move(to: CGPoint(x: -9, y: -rim))
            path.addCurve(
                to: CGPoint(x: 9, y: -rim), control1: CGPoint(x: -9, y: -10), control2: CGPoint(x: 9, y: -10))
            path.closeSubpath()
        }
        context.fill(bowl, with: .color(Paint.ice.opacity(0.7)))
        var wine = context
        wine.clip(to: bowl)
        wine.fill(.box(-10, -18 - 26 * full, 20, 40), with: .color(sparkling))
        context.ink(bowl, 1.4)
        context.gloss(.box(-6, -44, 2.4, 14, round: 1), 0.8)
    }

    /// Where a bottle ends, above the hand that holds it.
    static let mouth: CGFloat = 66

    /// A bottle around the hand that holds it.
    static func bottle(in context: GraphicsContext) {
        let shape = Path.lathe([(5.5, -64), (6, -42), (14, -24), (15.5, 0), (15, 22), (0, 25)])
        context.paint(shape, Paint.pine, outline: 0)
        var inside = context
        inside.clip(to: shape)
        inside.paint(.box(-20, -70, 40, 28), Paint.gold, outline: 1.2)
        inside.paint(.box(-20, -13, 40, 24), Paint.warm, outline: 1.2)
        context.fill(.star(0, -1, outer: 7, inner: 3), with: .color(Paint.cranberry))
        context.ink(shape, 1.7)
        context.gloss(.blob([(-10, -20), (-7, -24), (-7, 14), (-10, 14)]), 0.35)
    }

    // MARK: In the air

    /// The way through the air of something that was thrown `height` high.
    static func arc(_ from: CGPoint, _ to: CGPoint, _ way: Double, height: CGFloat) -> CGPoint {
        let point = from.mixed(with: to, by: way)
        return CGPoint(x: point.x, y: point.y - 4 * height * way * (1 - way))
    }

    /// Draws something that stands on `point` and turns around its middle.
    static func spinning(
        at point: CGPoint, turns: Double, _ context: GraphicsContext, _ draw: (GraphicsContext) -> Void
    ) {
        var thing = context
        thing.translateBy(x: point.x, y: point.y - 20)
        thing.rotate(by: .radians(turns * 2 * .pi))
        thing.translateBy(x: 0, y: 20)
        draw(thing)
    }
}
