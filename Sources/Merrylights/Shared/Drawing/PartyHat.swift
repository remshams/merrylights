import SwiftUI

/// A paper hat for a character, in a 64 by 64 box like that of a charm.
struct PartyHat {
    /// The height of the brim in the box.
    let base: CGFloat
    let width: CGFloat
    let height: CGFloat
    let paper: Color
    let dots: Color

    func draw(in context: GraphicsContext) {
        let (left, right, tip) = (32 - width / 2, 32 + width / 2, base - height)
        let cone = Path.polygon([(left, base), (32, tip), (right, base)])
        context.paint(cone, paper)
        var inside = context
        inside.clip(to: cone)
        for (x, y) in [(-0.25, 0.14), (0.08, 0.2), (0.31, 0.1), (-0.1, 0.42), (0.14, 0.5), (0, 0.72)] {
            inside.fill(.circle(32 + x * width, base - y * height, width * 0.075), with: .color(dots))
        }
        context.ink(cone)
        context.tube(.line([(left, base), (right, base)]), 2.6, dots, edge: 4.6)
        context.paint(.star(32, tip, outer: 6.5, inner: 3, points: 8), dots, outline: 1)
    }
}
