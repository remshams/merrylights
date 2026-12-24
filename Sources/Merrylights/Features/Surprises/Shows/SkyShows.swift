import MerryCore
import SwiftUI

/// Curtains of light along the top of the screen.
enum NorthernLightsShow: SurpriseShow {
    static let stills = [(name: "northern-lights", time: 9.0)]
    static let isSky = true
    static let frameRate = FrameRate.smooth

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.snowflake, variant: 0, isLit: true, in: box) }

    static func addSky(_ set: StageSet, to batch: inout SpriteBatch) {
        NorthernLights.add(to: &batch, size: set.size, time: set.time, strength: set.fade(4))
    }
}

/// The curtains themselves, which the night show draws too.
enum NorthernLights {
    private static let curtains: [(hue: SIMD4<Float>, top: UInt32, offset: Double, height: Double)] = [
        (Color(hex: 0x2BFF9B).components, 0x7A4DFF, 0, 0.46),
        (Color(hex: 0x1FE3C2).components, 0xFF4FB8, 2.1, 0.36),
        (Color(hex: 0x7CFF5E).components, 0x37A8FF, 4.4, 0.28),
    ]
    private static let stripWidth: CGFloat = 8

    static func add(to batch: inout SpriteBatch, size: CGSize, time: Double, strength: Double) {
        guard strength > 0.01 else { return }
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
                batch.sprites.append(
                    .ray(
                        in: CGRect(x: x, y: top, width: stripWidth, height: bottom - top), color: curtain.hue,
                        top: curtain.top, strength: light))
            }
        }
    }
}

enum ShootingStarShow: SurpriseShow {
    static let stills = [(name: "shooting-stars", time: 6.4)]
    static let hasFigures = false

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.star, variant: 0, isLit: true, in: box) }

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
