import SwiftUI

/// Steps for figures on two legs.
enum Gait {
    /// Where a step has the feet after `way`, so that they never slide. The heights are above the ground, as negative
    /// numbers. `standing` is how far each foot is from the middle when the figure stands, which it does while `amount`
    /// is 0.
    static func feet(after way: CGFloat, stride: CGFloat, lift: CGFloat, standing: CGFloat, amount: CGFloat)
        -> (near: CGPoint, far: CGPoint)
    {
        let steps = Double(way / (4 * stride))
        func foot(_ cycle: Double, standing: CGFloat) -> CGPoint {
            let part = cycle - cycle.rounded(.down)
            let swing = max(0, part - 0.5) * 2
            let x = part < 0.5 ? stride * (1 - 4 * part) : stride * (2 * swing * swing * (3 - 2 * swing) - 1)
            return CGPoint(x: standing + (x - standing) * amount, y: -lift * sin(.pi * swing) * amount)
        }
        return (foot(steps, standing: standing), foot(steps + 0.5, standing: -standing))
    }

    /// How wide a figure looks that turns around on the spot. `way` goes from 0 to 1.
    static func width(turning way: Double) -> CGFloat { max(0.78, abs(1 - 2 * way)) }
}

extension GraphicsContext {
    /// Draws a figure that turns around `x`, see `Gait.width`.
    func turning(around x: CGFloat, way: Double) -> GraphicsContext {
        var figure = self
        figure.translateBy(x: x, y: 0)
        figure.scaleBy(x: Gait.width(turning: way), y: 1)
        figure.translateBy(x: -x, y: 0)
        return figure
    }
}
