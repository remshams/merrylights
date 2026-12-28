import SwiftUI

/// A paper scroll with a title in handwriting and a line below. Don't mirror its context, because it has to be read.
struct Scroll {
    let title: String
    let line: String

    /// `open` goes from 0 to 1 while it rolls out to both sides of the origin.
    func draw(open: Double, in context: GraphicsContext) {
        guard open > 0.01 else { return }
        let title = context.resolve(Text(title).font(TextRole.script(34)).foregroundStyle(Paint.wine))
        let line = context.resolve(
            Text(line).font(.system(size: 19, weight: .medium, design: .serif)).foregroundStyle(Paint.ink))
        let room = CGSize(width: 900, height: 100)
        let width = max(title.measure(in: room).width, line.measure(in: room).width) + 70
        var paper = context
        paper.clip(to: .box(-width / 2 * open, -80, width * open, 160))
        paper.fill(.box(-width / 2, -46, width, 92), with: .color(Color(hex: 0xFFF8E6)))
        paper.ink(.box(-width / 2 - 9, -46, width + 18, 92))
        paper.ink(.box(-width / 2 + 6, -40, width - 12, 80, round: 4), 1.3, Paint.gold)
        paper.draw(title, at: CGPoint(x: 0, y: -14))
        paper.draw(line, at: CGPoint(x: 0, y: 20))
        for side in [-1.0, 1] {
            context.paint(.box(side * width / 2 * open - 7, -52, 14, 104, round: 7), Paint.gold)
        }
    }
}
