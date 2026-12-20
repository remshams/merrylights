import MerryCore
import SwiftUI

/// A gingerbread man runs for his life, and Santa runs for his cookie.
enum GingerbreadShow: SurpriseShow {
    static let stills = [(name: "gingerbread", time: 3), (name: "gingerbread-returns", time: 8.6)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.gingerbread, variant: 0, isLit: true, in: box) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        // They cross the screen twice. On the way back the cookie has turned the tables.
        let half = set.duration / 2
        let isReturn = set.time > half
        let along = (set.time.truncatingRemainder(dividingBy: half)) / half
        let travel = (set.size.width + 900) * along - 450
        let gap: CGFloat = 250 - 60 * sin(along * .pi)
        let runsRight = isReturn == set.isMirrored
        func place(_ offset: CGFloat) -> CGFloat {
            runsRight ? travel + offset : set.size.width - travel - offset
        }
        let cookie = place(isReturn ? 0 : gap)
        let santa = place(isReturn ? gap : 0)
        dust(at: cookie, set, context)
        dust(at: santa, set, context)
        runSanta(at: santa, facesRight: runsRight, isScared: isReturn, set, context)
        runCookie(at: cookie, facesRight: runsRight, isBrave: isReturn, set, context)
    }

    private static func runCookie(
        at x: CGFloat, facesRight: Bool, isBrave: Bool, _ set: StageSet, _ context: GraphicsContext
    ) {
        let phase = set.time * 15
        let hop = abs(sin(phase)) * 14
        var runner = context
        runner.translateBy(x: x, y: set.ground - 46 - hop)
        if !facesRight { runner.scaleBy(x: -1, y: 1) }
        runner.rotate(by: .radians(0.16 + sin(phase) * 0.12))
        runner.picture(at: .zero, size: 92) { CharmArt.draw(.gingerbread, variant: 0, isLit: sin(phase) > 0, in: $0) }
        if isBrave {
            // He found a candy cane and is not afraid to use it.
            runner.picture(at: CGPoint(x: 44, y: -26 + sin(phase) * 6), size: 62, angle: 0.5) {
                CharmArt.draw(.candyCane, variant: 0, isLit: false, in: $0)
            }
        } else {
            for index in 0..<3 {
                let drop = (set.time * 2 + Double(index) / 3).truncatingRemainder(dividingBy: 1)
                runner.fill(
                    .oval(-26 - drop * 34, -44 - Double(index) * 9 + drop * 18, 4, 7),
                    with: .color(Paint.frost.opacity(1 - drop)))
            }
        }
    }

    private static func runSanta(
        at x: CGFloat, facesRight: Bool, isScared: Bool, _ set: StageSet, _ context: GraphicsContext
    ) {
        let phase = set.time * 11
        var runner = context
        runner.translateBy(x: x, y: set.ground - abs(sin(phase)) * 8)
        if !facesRight { runner.scaleBy(x: -1, y: 1) }
        runner.scaleBy(x: 1.35, y: 1.35)
        runner.rotate(by: .radians(isScared ? -0.06 : 0.1))
        func leg(_ offset: Double) {
            let swing = sin(phase + offset) * 17
            let lift = max(0, cos(phase + offset)) * 9
            runner.tube(.curve([(0, -24), (swing * 0.6, -14), (swing, -7 - lift)]), 10, Paint.cranberry, edge: 13)
            runner.paint(
                .blob([
                    (swing - 6, -10 - lift), (swing + 5, -10 - lift), (swing + 15, -4 - lift), (swing + 14, -lift),
                    (swing - 6, -lift),
                ]),
                Paint.iron)
        }
        func arm(_ offset: Double, holds: Bool) {
            let swing = isScared ? -8 + sin(phase * 1.6 + offset) * 6 : sin(phase + offset) * 14
            let hand: (CGFloat, CGFloat) = isScared ? (20 + swing, -118) : (20 + swing * 0.5, -44 + swing * 0.5)
            runner.tube(.curve([(2, -56), (12 + swing * 0.4, -50), hand]), 9, Paint.cranberry, edge: 12)
            if holds, !isScared {
                runner.paint(.box(hand.0 - 1, hand.1 - 18, 13, 20, round: 2), Color(hex: 0xEAF6FF), outline: 1.2)
                runner.fill(.box(hand.0 + 0.5, hand.1 - 12, 10, 13, round: 1), with: .color(.white))
            }
            runner.ball(hand.0, hand.1, 5.5, Paint.snow, outline: 1.2)
        }
        arm(.pi, holds: false)
        leg(.pi)
        runner.paint(
            .blob([(0, -68), (-20, -54), (-23, -32), (-12, -20), (14, -20), (24, -34), (19, -56)]), Paint.cranberry)
        runner.paint(
            .blob([(-21, -24), (0, -19), (22, -24), (21, -17), (0, -13), (-20, -17)]), Paint.snow, outline: 1.2)
        runner.paint(.box(-22, -40, 45, 6.5, round: 2), Paint.ink, outline: 0)
        runner.paint(.box(6, -42, 11, 10, round: 2), Paint.gold, outline: 1.2)
        leg(0)
        runner.picture(at: CGPoint(x: 6, y: -82), size: 52, angle: sin(phase) * 0.05) {
            CharmArt.draw(.santa, variant: 0, isLit: false, in: $0)
        }
        arm(0, holds: true)
    }

    private static func dust(at x: CGFloat, _ set: StageSet, _ context: GraphicsContext) {
        for index in 0..<5 {
            let age = (set.time * 2.2 + Double(index) / 5).truncatingRemainder(dividingBy: 1)
            let side = scatter(index + Int(set.time * 2.2 + Double(index) / 5) * 7, 13) * 50 - 25
            context.fill(
                .circle(x + side, set.ground - 4 - age * 14, 4 + age * 9),
                with: .color(.white.opacity(0.55 * (1 - age))))
        }
    }
}
