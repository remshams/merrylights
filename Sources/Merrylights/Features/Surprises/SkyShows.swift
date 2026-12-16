import MerryCore
import SwiftUI

/// Curtains of light along the top of the screen.
enum NorthernLights {
    private static let curtains: [(hue: Color, top: Color, offset: Double, height: Double)] = [
        (Color(hex: 0x2BFF9B), Color(hex: 0x7A4DFF), 0, 0.46),
        (Color(hex: 0x1FE3C2), Color(hex: 0xFF4FB8), 2.1, 0.36),
        (Color(hex: 0x7CFF5E), Color(hex: 0x37A8FF), 4.4, 0.28),
    ]
    private static let stripWidth: CGFloat = 8

    static func draw(size: CGSize, time: Double, strength: Double, in context: GraphicsContext) {
        guard strength > 0.01 else { return }
        var sky = context
        sky.blendMode = .plusLighter
        for curtain in curtains {
            for x in stride(from: CGFloat(0), to: size.width, by: stripWidth) {
                let along = Double(x / size.width) * 6 + curtain.offset
                let fold = sin(along * 1.7 + time * 0.35) + 0.5 * sin(along * 4.1 - time * 0.5)
                let ray = 0.55 + 0.45 * sin(along * 13 + time * 0.9 + fold * 2)
                let patch = max(0, 0.5 + 0.5 * sin(along * 0.9 - time * 0.22))
                let bottom = size.height * (curtain.height + fold * 0.06)
                let top = bottom - size.height * (0.24 + 0.1 * ray)
                let light = 0.42 * strength * ray * patch
                guard light > 0.01 else { continue }
                sky.fill(
                    Path(CGRect(x: x, y: top, width: stripWidth, height: bottom - top)),
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: curtain.top.opacity(0), location: 0),
                            .init(color: curtain.top.opacity(light * 0.5), location: 0.35),
                            .init(color: curtain.hue.opacity(light), location: 0.86),
                            .init(color: curtain.hue.opacity(0), location: 1),
                        ]), startPoint: CGPoint(x: x, y: top), endPoint: CGPoint(x: x, y: bottom)))
            }
        }
    }
}

enum ShootingStarShow {
    private static let starts = [0.2, 1.3, 1.9, 3.1, 3.6, 4.4, 5.7]

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        for (index, start) in starts.enumerated() {
            let progress = (set.time - start) / 1.5
            guard progress > 0, progress < 1 else { continue }
            // The last one is the big one.
            let scale: CGFloat = index == starts.count - 1 ? 2.2 : 0.8 + scatter(index, 25) * 0.6
            let x = set.size.width * (0.05 + scatter(index + set.seed, 26) * 0.5)
            let from = CGPoint(x: x, y: set.size.height * (0.06 + scatter(index, 27) * 0.25))
            let reach = set.size.width * 0.5
            let eased = 1 - pow(1 - progress, 2)
            let head = CGPoint(x: set.x(from.x + eased * reach), y: from.y + eased * reach * 0.34)
            let tail = CGPoint(
                x: set.x(from.x + max(0, eased - 0.4) * reach), y: from.y + max(0, eased - 0.4) * reach * 0.34)
            let light = sin(progress * .pi)
            for (width, opacity) in [(9.0, 0.25), (4, 0.6), (1.6, 1)] {
                context.stroke(
                    Path.line([(tail.x, tail.y), (head.x, head.y)]),
                    with: .linearGradient(
                        Gradient(colors: [Paint.gold.opacity(0), Paint.warm.opacity(opacity * light)]),
                        startPoint: tail,
                        endPoint: head),
                    style: StrokeStyle(lineWidth: width * scale, lineCap: .round))
            }
            context.glow(at: head, radius: 60 * scale, color: Paint.warm, strength: light)
            var star = context
            star.opacity *= light
            star.translateBy(x: head.x, y: head.y)
            star.rotate(by: .radians(progress * 5))
            star.paint(.star(0, 0, outer: 16 * scale, inner: 7 * scale), Color(hex: 0xFFE27A), outline: 1.2)
        }
    }
}
