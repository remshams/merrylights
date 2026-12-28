import SwiftUI

/// A table that is laid for four. The origin is on the floor below its middle.
enum LaidTable {
    /// Where the chairs stand.
    static let seats: [CGFloat] = [-273, -91, 91, 273]
    /// What stands on the table stands here.
    static let top: CGFloat = -116
    /// Where a hat rests on the back of a chair.
    static let hatHeight: CGFloat = -236

    private static let half: CGFloat = 374
    private static let wood = Color(hex: 0x9A5B33)

    // MARK: Chairs

    /// The chair of a guest, in the middle of the origin.
    static func chair(_ seat: Int, in context: GraphicsContext) {
        for side in [-1.0, 1] {
            context.tube(.line([(side * 38, -96), (side * 41, -4)]), 9, wood.darker(0.25), edge: 12.5)
            context.tube(.line([(side * 36, -90), (side * 40, -214)]), 10, wood, edge: 13.5)
            context.ball(side * 40, -220, 7.5, Paint.gold)
        }
        let back = Path.blob([
            (-36, -120), (-39, -170), (-37, -210), (-20, -222), (0, -238), (20, -222), (37, -210), (39, -170),
            (36, -120), (0, -114),
        ])
        context.paint(back, wood, outline: 1.8)
        let cushion = Path.blob([
            (-27, -128), (-29, -170), (-27, -202), (-14, -211), (0, -224), (14, -211), (27, -202), (29, -170),
            (27, -128), (0, -123),
        ])
        context.paint(cushion, [Paint.cranberry, Paint.frost, Paint.pine, Paint.amber][seat], outline: 1.4)
        for (x, y) in [(0.0, -200.0), (-13, -176), (13, -176), (0, -152)] {
            context.ball(x, y, 2.6, Paint.gold, outline: 0.9)
        }
    }

    // MARK: Hats

    /// The hat of a guest, with its brim on the origin.
    static func hat(_ seat: Int, in context: GraphicsContext) {
        switch seat {
        case 0: topHat(context)
        case 1: partyCone(context)
        case 2: paperCrown(context)
        default: bobbleHat(context)
        }
    }

    private static func topHat(_ context: GraphicsContext) {
        context.paint(.oval(0, 0, 76, 15), Paint.iron, outline: 1.7)
        context.paint(
            .blob([(-24, 0), (-23, -26), (-27, -52), (0, -56), (27, -52), (23, -26), (24, 0), (0, 4)]), Paint.iron,
            outline: 1.7)
        context.paint(
            .polygon([(-23.5, -15), (23.5, -15), (24, -1), (0, 3), (-24, -1)]), Paint.cranberry, outline: 1.2)
        context.gloss(.blob([(-17, -46), (-12, -46), (-12, -20), (-16, -20)]), 0.3)
    }

    private static func partyCone(_ context: GraphicsContext) {
        let cone = Path.polygon([(-27, 2), (0, -66), (27, 2)])
        context.paint(cone, Paint.gold, outline: 0)
        var stripes = context
        stripes.clip(to: cone)
        for y in [-52.0, -31, -10] { stripes.ink(.line([(-30, y + 12), (30, y - 8)]), 8, Paint.cranberry) }
        context.ink(cone, 1.7)
        context.tube(.curve([(-27, 2), (0, 6), (27, 2)]), 5, Paint.frost, edge: 8)
        for angle in stride(from: 0.0, to: 2 * .pi, by: .pi / 4) {
            context.tube(
                .line([(0, -66), (12 * cos(angle), -66 + 12 * sin(angle))]), 3.6, Paint.frost, edge: 6)
        }
        context.ball(0, -66, 6, Paint.frost, outline: 0)
    }

    private static func paperCrown(_ context: GraphicsContext) {
        context.paint(
            .polygon([
                (-31, 3), (-36, -36), (-19, -18), (-12, -44), (0, -20), (12, -44), (19, -18), (36, -36), (31, 3),
            ]), Paint.gold, outline: 1.7)
        for (x, y) in [(-36.0, -37.0), (-12, -46), (12, -46), (36, -37)] {
            context.ball(x, y, 4.4, Paint.cranberry, outline: 1.2)
        }
        for (x, color) in [(-17.0, Paint.pine), (0, Paint.cranberry), (17, Paint.pine)] {
            context.ball(x, -8, 4.4, color, outline: 1.2)
        }
    }

    private static func bobbleHat(_ context: GraphicsContext) {
        let wool = Path.blob([(-30, -4), (-29, -28), (-15, -47), (0, -51), (15, -47), (29, -28), (30, -4), (0, 0)])
        context.paint(wool, Paint.frost, outline: 0)
        var knit = context
        knit.clip(to: wool)
        knit.ink(
            .line([(-32, -24), (-21, -34), (-11, -24), (0, -34), (11, -24), (21, -34), (32, -24)]), 5, Paint.snow)
        context.ink(wool, 1.7)
        context.paint(.box(-33, -13, 66, 17, round: 7), Paint.cranberry, outline: 1.6)
        for x in stride(from: -22.0, through: 22, by: 11) { context.ink(.line([(x, -10), (x, 1)]), 1.4) }
        context.ball(0, -58, 12, Paint.snow)
    }

    // MARK: Table

    /// The bare table, which the cloth hides at first.
    static func table(in context: GraphicsContext) {
        for side in [-1.0, 1] {
            for (x, shade) in [(272.0, 0.3), (334, 0.0)] {
                context.paint(
                    .lathe([(9, -100), (12, -84), (6, -76), (10, -50), (6, -14), (9, 0)])
                        .applying(.init(translationX: side * x, y: 0)), wood.darker(shade), outline: 1.7)
            }
        }
        context.paint(.box(-half + 14, -106, 2 * half - 28, 24, round: 4), wood.darker(0.2), outline: 1.7)
        context.paint(board, wood, outline: 1.8)
        for (x, y) in [(-200.0, -119.0), (-60, -113), (110, -120), (230, -114)] {
            context.ink(.line([(x - 40, y), (x + 40, y)]), 1.4, wood.darker(0.35))
        }
    }

    private static let board = Path.polygon([
        (-half, -108), (-half + 22, -126), (half - 22, -126), (half, -108), (half, -102), (-half, -102),
    ])

    /// Somebody who has the cloth by its hem.
    struct Grip {
        /// Where the hand took hold of it, and where the hand is now.
        let from: CGFloat
        let hand: CGPoint
        /// 0 is an open hand, 1 a fist.
        let hold: Double
    }

    /// The cloth on the table, and on its way down to somebody on the floor. `pull` goes from 0, on the table, to 1, a
    /// blanket. The part next to `grip` goes first. `whip` throws the hem next to it up to the table, from 0 to 1.
    /// `middle` is where the hip of the sleeper is, and `breath` lifts the blanket a little.
    /// Champagne has made it wet from the left up to `wet`.
    static func cloth(
        pull: Double, whip: Double, grip: Grip, middle: CGFloat, breath: CGFloat, wet: CGFloat,
        in context: GraphicsContext
    ) {
        /// `across` goes from the left to the right, `down` from the back of the table to the hem.
        func point(_ across: Double, _ down: Double) -> (CGFloat, CGFloat) {
            var place = onTable(across, down)
            if down > edge {
                let lift = 74 * whip * StageSet.ease(-60, 50, at: place.x) * (0.9 + 0.1 * cos(across * 19))
                place.y -= lift * (down - edge) / (1 - edge)
            }
            let late = min(1, abs(place.x - grip.from) / 700)
            // The hem goes with the hand, and drags along what is next to it.
            let near = exp(-pow((place.x - grip.from) / 150, 2))
            let dragged = grip.hold * near * StageSet.progress(edge * 0.4, 0.75, at: down)
            let inHand = CGPoint(x: grip.hand.x + (place.x - grip.from) * 0.12, y: grip.hand.y)
            place = place.mixed(with: inHand, by: dragged)
            guard pull > 0 else { return (place.x, place.y) }
            let way = StageSet.ease(0.45 * late, 0.55 + 0.45 * late, at: pull)
            let end = asBlanket(across, down, middle: middle, breath: breath)
            // It gathers above him first, and then it falls.
            let mixed = place.mixed(with: end, by: way)
            return (mixed.x, place.y + (end.y - place.y) * way * way)
        }
        func line(_ down: (Double) -> Double) -> [(CGFloat, CGFloat)] {
            stride(from: 0.0, through: 1, by: 1.0 / 84).map { point($0, down($0)) }
        }
        let hem = line { 1 - 0.1 * (1 - abs(sin($0 * 7 * .pi))) }
        let shape = Path.polygon(line { _ in 0 } + hem.reversed())
        context.fill(shape, with: .color(Paint.snow))
        var folds = context
        folds.clip(to: shape)
        for index in 0..<7 {
            let across = (Double(index) + 0.5) / 7
            folds.fill(
                .polygon([
                    point(across - 0.006, edge + 0.02), point(across + 0.006, edge + 0.02), point(across + 0.017, 1),
                    point(across - 0.017, 1),
                ]), with: .color(Paint.shade.opacity(0.75)))
        }
        for (x, down, size) in stains where x < wet {
            let (across, high) = point((x / half + 1) / 2, down)
            folds.fill(.oval(across, high, size, size * 0.5), with: .color(Drinks.sparkling.opacity(0.75)))
        }
        // Tight folds between the table and the fist.
        for spread in [-0.16, -0.09, -0.03, 0.03, 0.08] where grip.hold > 0 {
            let start = point(min(0.99, 0.5 + grip.from / (2 * half) + spread), edge)
            folds.ink(.line([start, (grip.hand.x, grip.hand.y)]), 3 * grip.hold, Paint.shade)
        }
        for (shift, width, color) in [(-9.0, 6.0, Paint.cranberry), (-19, 2, Paint.gold)] {
            folds.ink(.line(hem.map { ($0.0, $0.1 + shift) }), width, color)
        }
        folds.ink(.line(line { _ in edge }), 1.8, Paint.ink.opacity(1 - min(1, pull * 1.6)))
        context.ink(shape, 1.8)
    }

    private static let stains: [(x: CGFloat, down: Double, size: CGFloat)] = [
        (-205, 0.4, 26), (-20, 0.42, 30), (14, 0.66, 16), (168, 0.4, 28), (196, 0.62, 15),
    ]

    /// Where the top of the table ends and the cloth hangs down.
    private static let edge = 0.18

    private static func onTable(_ across: Double, _ down: Double) -> CGPoint {
        let side = 2 * across - 1
        guard down < edge else { return CGPoint(x: side * (half + 6), y: -108 + 86 * (down - edge) / (1 - edge)) }
        return CGPoint(x: side * (half - 16 + 22 * down / edge), y: -127 + 19 * down / edge)
    }

    /// It covers him from the chest to the feet.
    private static func asBlanket(_ across: Double, _ down: Double, middle: CGFloat, breath: CGFloat) -> CGPoint {
        let ridge: [CGFloat] = [-14, -54, -66, -62, -52, -44, -40, -34, -8]
        let place = across * Double(ridge.count - 1)
        let index = min(ridge.count - 2, Int(place))
        let height = ridge[index] + (ridge[index + 1] - ridge[index]) * StageSet.smooth(place - Double(index))
        let floor = 9 + 4 * sin(across * 14)
        let lift = breath * sin(.pi * min(1, across * 1.6))
        return CGPoint(
            x: middle - 92 + 276 * across + 10 * (down - 0.5), y: (height - lift) + (floor - height + lift) * down)
    }

    /// A plate with a napkin that nobody unfolds.
    static func plate(in context: GraphicsContext) {
        context.paint(.oval(0, 0, 62, 10), Paint.shade, outline: 1.4)
        context.fill(.oval(0, -1, 46, 5), with: .color(Paint.snow))
        context.paint(
            .polygon([(-4, -2), (-19, -21), (-8, -25), (0, -29), (8, -25), (19, -21), (4, -2)]), Paint.cranberry,
            outline: 1.4)
        for x in [-9.0, 0, 9] { context.ink(.line([(x * 0.2, -4), (x, -24)]), 1) }
    }
}
