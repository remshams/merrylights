import SwiftUI

/// A paper hat for a character, in the 64 by 64 box of its charm.
struct PartyHat {
    static let snowman = PartyHat(base: 18.5, width: 28, height: 40, paper: Paint.cranberry, dots: Paint.gold)
    static let penguin = PartyHat(base: 16, width: 29, height: 34, paper: Color(hex: 0x2D8CFF), dots: Paint.gold)
    static let smallPenguin = PartyHat(base: 16, width: 29, height: 34, paper: Paint.gold, dots: Paint.cranberry)
    static let luckyPig = PartyHat(base: 11, width: 18, height: 24, paper: Paint.cranberry, dots: Paint.gold)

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
