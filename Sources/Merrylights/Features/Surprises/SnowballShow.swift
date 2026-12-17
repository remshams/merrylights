import MerryCore
import SwiftUI

/// Two snowmen throw snowballs until one of them hits you.
enum SnowballShow: SurpriseShow {
    static let stills = [(name: "snowballs", time: 4.2), (name: "snowball-hits-you", time: 10.6)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.snowman, variant: 0, isLit: true, in: box) }

    private struct Throw {
        let time: Double
        let isFromLeft: Bool
        let hits: Bool
    }

    private static let throwsInOrder = [
        Throw(time: 2.2, isFromLeft: true, hits: false), Throw(time: 3.4, isFromLeft: false, hits: true),
        Throw(time: 4.7, isFromLeft: true, hits: true), Throw(time: 5.9, isFromLeft: false, hits: false),
        Throw(time: 6.6, isFromLeft: true, hits: true), Throw(time: 7.5, isFromLeft: false, hits: true),
    ]
    private static let flight = 0.95
    private static let lastThrow = 9.0
    private static let splat = 9.7
    private static let bodySize: CGFloat = 170

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let rise = set.ease(0.3, 1.4) - set.ease(set.duration - 1.6, set.duration - 0.4)
        let left = CGPoint(x: set.size.width * 0.24, y: set.ground + 90 - rise * (bodySize / 2 + 86))
        let right = CGPoint(x: set.size.width * 0.76, y: left.y)
        snowman(at: left, isLeft: true, set, context)
        snowman(at: right, isLeft: false, set, context)
        for ball in throwsInOrder { fly(ball, left: left, right: right, set, context) }
        finalBall(from: right, set, context)
    }

    private static func snowman(at point: CGPoint, isLeft: Bool, _ set: StageSet, _ context: GraphicsContext) {
        let recoil =
            throwsInOrder.filter { $0.isFromLeft != isLeft && $0.hits }
            .map { impact in
                max(0, exp(-(set.time - impact.time - flight) * 4)) * (set.time > impact.time + flight ? 1 : 0)
            }
            .max() ?? 0
        let windUp = throwsInOrder.contains { $0.isFromLeft == isLeft && abs(set.time - $0.time) < 0.25 }
        let angle = (isLeft ? -1 : 1) * (recoil * 0.4) + (windUp ? (isLeft ? 0.14 : -0.14) : 0)
        var body = context
        body.translateBy(x: point.x, y: point.y + bodySize / 2)
        body.rotate(by: .radians(angle))
        body.picture(at: CGPoint(x: 0, y: -bodySize / 2), size: bodySize, mirrored: !isLeft) {
            CharmArt.draw(.snowman, variant: 0, isLit: windUp, in: $0)
        }
        if recoil > 0.05 { burst(at: CGPoint(x: point.x, y: point.y - 30), age: 1 - recoil, context) }
    }

    private static func fly(
        _ ball: Throw, left: CGPoint, right: CGPoint, _ set: StageSet, _ context: GraphicsContext
    ) {
        let progress = (set.time - ball.time) / flight
        guard progress > 0, progress < (ball.hits ? 1 : 1.5) else { return }
        let from = ball.isFromLeft ? left : right
        let to = ball.isFromLeft ? right : left
        let arc = 200.0 + (ball.hits ? 0 : 130)
        let x = from.x + (to.x - from.x) * progress
        let y = from.y - 40 - 4 * arc * progress * (1 - progress)
        for trail in 1..<6 {
            let past = progress - Double(trail) * 0.035
            let point = CGPoint(x: from.x + (to.x - from.x) * past, y: from.y - 40 - 4 * arc * past * (1 - past))
            context.fill(
                .circle(point.x, point.y, 8 - CGFloat(trail)), with: .color(.white.opacity(0.4 - Double(trail) * 0.06)))
        }
        context.ball(x, y, 13, Paint.snow)
    }

    private static func burst(at point: CGPoint, age: Double, _ context: GraphicsContext) {
        for index in 0..<18 {
            let angle = scatter(index, 14) * 2 * .pi
            let distance = 20 + age * (60 + scatter(index, 15) * 60)
            context.fill(
                .circle(
                    point.x + cos(angle) * distance, point.y + sin(angle) * distance + age * age * 60,
                    3 + scatter(index, 16) * 5),
                with: .color(.white.opacity(1 - age)))
        }
    }

    /// The last ball flies at the viewer, hits the glass and slides down.
    private static func finalBall(from point: CGPoint, _ set: StageSet, _ context: GraphicsContext) {
        let center = CGPoint(x: set.size.width * 0.5, y: set.size.height * 0.42)
        if set.time > lastThrow, set.time < splat {
            let progress = set.progress(lastThrow, splat)
            let x = point.x + (center.x - point.x) * progress
            let y = point.y + (center.y - point.y) * progress - sin(progress * .pi) * 120
            context.ball(x, y, 13 + progress * progress * 90, Paint.snow, outline: 1.5 + progress * 2)
        }
        guard set.time > splat else { return }
        let age = set.time - splat
        let slide = pow(max(0, age - 0.7), 1.7) * 40
        let fade = 1 - set.progress(splat + 2.4, splat + 3.8)
        var glass = context
        glass.opacity *= fade
        let outline = (0..<22).map { index -> (CGFloat, CGFloat) in
            let angle = Double(index) / 22 * 2 * .pi
            let radius =
                (index.isMultiple(of: 2) ? 150.0 : 95) * (0.8 + scatter(index, 17) * 0.45) * min(1, age * 14 + 0.4)
            let drip = sin(angle) > 0.2 ? slide * (0.3 + scatter(index, 18) * 1.6) : slide * 0.4
            return (center.x + cos(angle) * radius, center.y + sin(angle) * radius + drip)
        }
        glass.fill(.blob(outline), with: .color(Paint.shade.opacity(0.95)))
        var inner = glass
        inner.translateBy(x: center.x - 5, y: center.y - 7 + slide * 0.3)
        inner.scaleBy(x: 0.9, y: 0.9)
        inner.translateBy(x: -center.x, y: -center.y)
        inner.fill(.blob(outline), with: .color(Paint.snow))
        for index in 0..<16 {
            let angle = scatter(index, 19) * 2 * .pi
            let distance = 190 + scatter(index, 20) * 130
            glass.fill(
                .circle(
                    center.x + cos(angle) * distance, center.y + sin(angle) * distance + slide * 0.6,
                    4 + scatter(index, 21) * 13),
                with: .color(Paint.snow))
        }
    }
}
