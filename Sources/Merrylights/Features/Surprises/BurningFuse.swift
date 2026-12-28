import MerryCore
import SwiftUI

/// The spark at the end of a burning fuse, and smoke. The glow is steady and every spark and puff lives only once, so
/// nothing flickers (ADR 0005).
enum BurningFuse {
    /// Draws the spark, what flies off it and the smoke behind it. `place` says where the fuse burnt at a moment, and is
    /// nil when it didn't. `strength` is 0 to 1, for a spark that lights up or goes out.
    static func draw(
        _ set: StageSet, in context: GraphicsContext, strength: Double = 1, scale: CGFloat = 1,
        smokes: Bool = true, place: (Double) -> CGPoint?
    ) {
        if smokes { smoke(set, in: context, rate: 60, life: 0.9, scale: scale, place: place) }
        for (index, born, age) in set.emissions(rate: 90, life: sparkLife) {
            guard let from = place(born) else { continue }
            spark(index, from: from, age: age, scale: scale, in: context)
        }
        guard let tip = place(set.time), strength > 0.01 else { return }
        context.glow(at: tip, radius: 84 * scale, color: Paint.candleGlow, strength: strength)
        var core = context
        core.opacity *= strength
        core.fill(.circle(tip.x, tip.y, 9 * scale), with: .color(Paint.carrot))
        core.fill(.circle(tip.x, tip.y, 6.5 * scale), with: .color(Paint.gold))
        core.fill(.circle(tip.x, tip.y, 3.8 * scale), with: .color(.white))
    }

    private static let sparkLife = 0.55

    private static func spark(
        _ index: Int, from: CGPoint, age: Double, scale: CGFloat, in context: GraphicsContext
    ) {
        let angle = scatter(index, 811) * 2 * .pi
        let speed = (70 + 150 * scatter(index, 812)) * scale
        func spot(_ age: Double) -> CGPoint {
            let way = (1 - exp(-age * 4)) / 4 * speed
            return CGPoint(x: from.x + cos(angle) * way, y: from.y + sin(angle) * way + 190 * scale * age * age)
        }
        let left = 1 - age / sparkLife
        let (tail, head) = (spot(max(0, age - 0.07)), spot(age))
        let color = index.isMultiple(of: 3) ? Paint.warm : index.isMultiple(of: 2) ? Paint.gold : Paint.carrot
        context.ink(
            .line([(tail.x, tail.y), (head.x, head.y)]), (0.8 + 2 * left) * min(scale, 1.5),
            color.opacity(min(1, left * 2)))
    }

    /// The trail of smoke of something that burns. Its puffs rise, grow, and shrink away.
    static func smoke(
        _ set: StageSet, in context: GraphicsContext, rate: Double, life: Double, scale: CGFloat = 1,
        cloud: Cloud = .smoke, place: (Double) -> CGPoint?
    ) {
        let bubbles = set.emissions(rate: rate, life: life).compactMap { index, born, age -> Cloud.Bubble? in
            guard let from = place(born) else { return nil }
            let way = age / life
            let sway = (scatter(index, 821) - 0.5) * 26 * way + sin(age * 3 + Double(index)) * 3
            let growth = (0.5 + 0.5 * StageSet.ease(0, 0.3, at: way)) * (1 - StageSet.ease(0.3, 1, at: way))
            return (
                from.x + sway * scale, from.y - (2 + 46 * way) * scale,
                (4 + 9 * scatter(index, 822)) * growth * scale
            )
        }
        cloud.draw(bubbles, in: context)
    }
}
