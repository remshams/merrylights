import MerryCore
import SwiftUI

/// A black cat strolls in, sits down, looks up, and jumps at the garland.
enum CatShow: SurpriseShow {
    static let stills = [(name: "cat-sits", time: 3.7), (name: "cat-jumps", time: 5.5)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.bauble, variant: 0, isLit: true, in: box) }

    private static let sits = 2.6
    private static let crouches = 4.2
    private static let jumps = 4.9
    private static let hits = 5.45
    private static let lands = 6.5
    private static let leaves = 8.4
    private static let scale: CGFloat = 1.7

    private static func spot(_ set: StageSet) -> CGFloat { set.x(set.size.width * 0.38) }

    static func effects(_ set: StageSet) -> GarlandEffects {
        guard set.time > hits - 0.1, set.time < hits + 0.35 else { return GarlandEffects() }
        let strength: Double = set.isMirrored ? 120 : -120
        return GarlandEffects(pushes: [
            .init(center: CGPoint(x: spot(set), y: StageSet.garlandHeight), reach: 420, strength: strength)
        ])
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let target = set.size.width * 0.38
        var x = target
        var y = set.ground
        if set.time < sits {
            x = -120 + (target + 120) * set.progress(0, sits)
        } else if set.time > leaves {
            x = target + (set.size.width - target + 160) * set.progress(leaves, set.duration)
        }
        if set.time > jumps, set.time < lands {
            let rise = set.progress(jumps, hits)
            let fall = set.progress(hits, lands)
            let peak = set.ground - 215
            y -= set.time < hits ? peak * (1 - pow(1 - rise, 2)) : peak * (1 - fall * fall)
        }
        var cat = context
        cat.translateBy(x: set.x(x), y: y)
        cat.scaleBy(x: scale * (set.isMirrored ? -1 : 1), y: scale)
        switch set.time {
        case ..<sits, leaves...: walk(phase: set.time * 7, in: cat)
        case ..<crouches: sit(set, looksUp: set.time > sits + 0.6, in: cat)
        case ..<jumps: crouch(wiggle: sin(set.time * 22) * 2, in: cat)
        case ..<lands: leap(set, in: cat)
        default: sit(set, looksUp: false, in: cat)
        }
        if set.time > hits, set.time < hits + 0.9 { scatterStars(set, context) }
    }

    private static let fur = Color(hex: 0x3A3346)

    private static func tail(_ points: [(CGFloat, CGFloat)], _ context: GraphicsContext) {
        context.tube(.curve(points), 7, fur, edge: 10)
    }

    private static func head(
        _ x: CGFloat, _ y: CGFloat, looksUp: Bool, isHappy: Bool = false, _ context: GraphicsContext
    ) {
        var head = context
        head.translateBy(x: x, y: y)
        if looksUp { head.rotate(by: .degrees(-28)) }
        head.paint(.polygon([(-14, -6), (-13, -24), (-2, -13)]), fur)
        head.paint(.polygon([(14, -6), (13, -24), (2, -13)]), fur)
        head.fill(.polygon([(-11, -10), (-11, -18), (-5, -12)]), with: .color(Paint.blush))
        head.fill(.polygon([(11, -10), (11, -18), (5, -12)]), with: .color(Paint.blush))
        head.paint(.oval(0, 0, 33, 27), fur)
        for x in [-6.5, 7.5] {
            if isHappy {
                head.ink(.curve([(x - 4, 0), (x, -4), (x + 4, 0)]), 2, Paint.gold)
            } else {
                head.fill(.oval(x, -1, 9, 10), with: .color(Color(hex: 0xD8F26A)))
                head.fill(.oval(x + 0.5, looksUp ? -2.5 : -1, looksUp ? 5.5 : 2.8, 8), with: .color(Paint.ink))
                head.fill(.circle(x - 0.8, -3.5, 1.2), with: .color(.white))
            }
        }
        head.fill(.polygon([(-1.5, 4), (2.5, 4), (0.5, 6.5)]), with: .color(Paint.blush))
        head.ink(.curve([(-4, 8), (-1.5, 9), (0.5, 6.5), (2.5, 9), (5, 8)]), 1.2, Paint.blush)
        for side in [-1.0, 1] {
            head.ink(.line([(side * 11, 4), (side * 22, 2)]), 0.9, .white.opacity(0.7))
            head.ink(.line([(side * 11, 6), (side * 22, 8)]), 0.9, .white.opacity(0.7))
        }
    }

    private static func collar(_ x: CGFloat, _ y: CGFloat, _ context: GraphicsContext) {
        context.paint(.box(x - 9, y - 2.5, 18, 5, round: 2.5), Paint.cranberry, outline: 1.1)
        context.ball(x + 2, y + 4, 3.2, Paint.gold, outline: 1)
    }

    private static func walk(phase: Double, in context: GraphicsContext) {
        func leg(_ x: CGFloat, _ offset: Double) {
            let swing = sin(phase + offset) * 8
            let lift = max(0, cos(phase + offset)) * 4
            let path = Path.curve([(x, -22), (x + swing * 0.4, -11), (x + swing, -3 - lift)])
            context.tube(path, 7, fur, edge: 10)
        }
        tail([(-34, -30), (-48, -38), (-50, -54 + sin(phase * 0.4) * 5), (-42, -62)], context)
        leg(-24, .pi)
        leg(20, 0.4)
        context.paint(
            .blob([(-36, -30), (-28, -42), (0, -38), (26, -42), (32, -30), (22, -18), (-6, -17), (-28, -17)]), fur)
        leg(-28, 0)
        leg(24, .pi + 0.4)
        collar(30, -36, context)
        head(37, -50 + sin(phase * 2) * 1, looksUp: false, context)
    }

    private static func sit(_ set: StageSet, looksUp: Bool, in context: GraphicsContext) {
        let flick = sin(set.time * 3.2) * 7
        tail([(-16, -6), (-34, -5), (-46, -10 + flick * 0.4), (-50, -20 + flick)], context)
        context.paint(.blob([(0, -52), (-14, -38), (-23, -14), (-18, 0), (16, 0), (19, -16), (13, -40)]), fur)
        context.paint(.oval(-4, -3, 16, 8), fur, outline: 1.2)
        context.paint(.oval(12, -3, 14, 8), fur, outline: 1.2)
        collar(3, -50, context)
        head(5, -64, looksUp: looksUp, isHappy: set.time > lands, context)
    }

    private static func crouch(wiggle: CGFloat, in context: GraphicsContext) {
        tail([(-32 + wiggle, -16), (-46, -14), (-56, -24 + wiggle * 3)], context)
        context.paint(
            .blob([(-36 + wiggle, -8), (-32 + wiggle, -30), (-12, -30), (14, -20), (28, -8), (20, 0), (-30, 0)]), fur)
        head(26, -22, looksUp: true, context)
    }

    private static func leap(_ set: StageSet, in context: GraphicsContext) {
        let isRising = set.time < hits + 0.15
        let swat = sin(set.time * 26) * 6
        tail([(-8, 8), (-16, 30), (-6, 46), (-14, 58)], context)
        for x in [-9.0, 9] {
            let hind = Path.curve([(x, 0), (x * 1.8, 14), (x * 1.4, isRising ? 34 : 20)])
            context.tube(hind, 8, fur, edge: 11)
        }
        context.paint(.blob([(0, -56), (-13, -44), (-16, -16), (-12, 4), (12, 4), (16, -16), (13, -44)]), fur)
        for x in [-10.0, 10] {
            let reach = isRising ? -102.0 : -78
            let paw = Path.curve([(x, -44), (x * 1.9, -70), (x * 1.5 + (x > 0 ? swat : -swat), reach)])
            context.tube(paw, 8, fur, edge: 11)
        }
        head(0, -66, looksUp: false, context)
    }

    private static func scatterStars(_ set: StageSet, _ context: GraphicsContext) {
        let age = set.time - hits
        for index in 0..<14 {
            let angle = scatter(index, 11) * 2 * .pi
            let distance = 50 + age * (90 + scatter(index, 12) * 120)
            let point = CGPoint(x: spot(set) + cos(angle) * distance, y: 60 + sin(angle) * distance * 0.7)
            context.fill(
                .star(point.x, point.y, outer: 9, inner: 3.6),
                with: .color((index.isMultiple(of: 2) ? Paint.gold : Color.white).opacity(1 - age / 0.9)))
        }
    }
}
