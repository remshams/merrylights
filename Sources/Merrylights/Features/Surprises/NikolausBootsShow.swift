import MerryCore
import SwiftUI

/// Boots line up along the bottom on the night before 6 December. Nikolaus fills them with oranges, nuts and chocolate,
/// and the last boot gets a Rute.
enum NikolausBootsShow: SurpriseShow {
    static let stills = [(name: "nikolaus-boots", time: 7.3), (name: "nikolaus-boots-2", time: 12.2)]

    static func emblem(_ box: GraphicsContext) {
        var bishop = box
        bishop.translateBy(x: 32, y: 95)
        bishop.scaleBy(x: 0.5, y: 0.5)
        head(gaze: 0, isStern: false, in: bishop)
    }

    private static let bootCount = 5
    private static let firstStop = 2.6
    private static let step = 2.0
    private static let travel = 0.6
    private static let finger = 1.2
    private static let leaves = 13.3
    private static let sinks = 13.8
    private static let bishopScale: CGFloat = 1.9
    private static let bootScale: CGFloat = 2.6
    private static let rim: CGFloat = 56
    private static let spacing: CGFloat = 200
    /// How far left of its boot Nikolaus stands, in screen points.
    private static let gap: CGFloat = 128
    private static let fall = 0.4

    private enum Treat { case mandarin, walnut, chocolate, rute }

    private struct Piece {
        let treat: Treat
        let dx: CGFloat
        let rise: CGFloat
        let delay: Double

        init(_ treat: Treat, _ dx: CGFloat, _ rise: CGFloat, _ delay: Double) {
            (self.treat, self.dx, self.rise, self.delay) = (treat, dx, rise, delay)
        }
    }

    /// What each boot gets. The last one is the one that did not behave.
    private static let loads: [[Piece]] = [
        [Piece(.mandarin, -7, 5, 0), Piece(.mandarin, 3, 8, 0.12), Piece(.mandarin, 10, 3, 0.24)],
        [Piece(.walnut, -8, 4, 0), Piece(.walnut, 1, 6, 0.12), Piece(.walnut, 9, 3, 0.24)],
        [Piece(.chocolate, -1, 10, 0), Piece(.mandarin, 8, 3, 0.15)],
        [Piece(.mandarin, -7, 4, 0), Piece(.chocolate, 1, 9, 0.12), Piece(.walnut, 9, 3, 0.24)],
        [Piece(.rute, 0, -4, 0)],
    ]

    private static let bootColors = [
        Paint.pine, Color(hex: 0x2D6BD8), Paint.cranberry, Color(hex: 0x8E5BD0), Paint.iron,
    ]

    // MARK: Timing

    private static func arrival(_ index: Int) -> Double { firstStop + step * Double(index) }
    private static func release(_ index: Int) -> Double { arrival(index) + 0.85 }

    private static func bootX(_ set: StageSet, _ index: Int) -> CGFloat {
        (set.size.width - spacing * CGFloat(bootCount - 1)) / 2 + spacing * CGFloat(index)
    }

    private static func standX(_ set: StageSet, _ index: Int) -> CGFloat { bootX(set, index) - gap }

    /// 0 to 1 with a soft start and stop while `time` goes from `start` to `end`.
    private static func smooth(_ start: Double, _ end: Double, _ time: Double) -> Double {
        let value = min(1, max(0, (time - start) / (end - start)))
        return value * value * (3 - 2 * value)
    }

    private static func at(_ set: StageSet, _ time: Double) -> StageSet {
        StageSet(size: set.size, time: time, surprise: set.surprise, seed: set.seed, garland: set.garland)
    }

    private static func bishopX(_ set: StageSet) -> CGFloat {
        let time = set.time
        let last = bootCount - 1
        if time < firstStop { return -170 + (standX(set, 0) + 170) * (1 - pow(1 - set.progress(0, firstStop), 2)) }
        if time >= leaves {
            let from = standX(set, last)
            return from + (set.size.width + 200 - from) * set.progress(leaves, set.duration - 0.2)
        }
        let index = min(last, Int((time - firstStop) / step))
        let wait = time - arrival(index) - (step - travel)
        guard index < last, wait > 0 else { return standX(set, index) }
        return standX(set, index) + (standX(set, index + 1) - standX(set, index)) * smooth(0, travel, wait)
    }

    // MARK: Drawing

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        var stage = context
        if set.isMirrored {
            stage.translateBy(x: set.size.width, y: 0)
            stage.scaleBy(x: -1, y: 1)
        }
        // He stands behind the boots, so the boots in front of him hide his hem and his staff.
        bishop(set, stage)
        for index in 0..<bootCount { boot(index, set, stage) }
    }

    private static func boot(_ index: Int, _ set: StageSet, _ context: GraphicsContext) {
        let pop =
            set.ease(0.2 + 0.25 * Double(index), 0.8 + 0.25 * Double(index))
            - set.ease(sinks + 0.3 * Double(index), sinks + 0.7 + 0.3 * Double(index))
        guard pop > 0 else { return }
        let hopTime = release(index) + 0.3 + 0.24 + fall
        let hop = 7 * sin(.pi * set.progress(hopTime, hopTime + 0.3))
        let isLast = index == bootCount - 1
        let droop = isLast ? -0.08 * set.ease(release(index) + fall, release(index) + 1.2) : 0

        var boot = context
        boot.translateBy(x: bootX(set, index), y: set.ground + (1 - pop) * 170 - hop)
        boot.scaleBy(x: bootScale, y: bootScale)
        boot.rotate(by: .radians(droop))
        let handStart = CGPoint(
            x: (standX(set, index) + 50 * bishopScale - bootX(set, index)) / bootScale,
            y: -122 * bishopScale / bootScale)
        for piece in loads[index] { fallingPiece(piece, from: handStart, release(index), set, boot) }
        bootShape(bootColors[index], in: boot)
        if !isLast { sparkles(since: release(index) + 0.6, set, boot) }
    }

    private static func fallingPiece(
        _ piece: Piece, from start: CGPoint, _ release: Double, _ set: StageSet, _ context: GraphicsContext
    ) {
        let begin = release + piece.delay
        guard set.time >= begin else { return }
        let drop = CGFloat(set.progress(begin, begin + fall))
        var item = context
        item.translateBy(
            x: start.x + (piece.dx - start.x) * drop,
            y: start.y + (-rim - piece.rise - start.y) * drop * drop)
        // The treats tip on the way down and land upright, so a Rute stands in the boot.
        item.rotate(by: .radians(sin(.pi * Double(drop)) * (piece.dx > 0 ? 1.2 : -1.2)))
        treat(piece.treat, in: item)
    }

    /// A few slow sparkles over a filled boot. They fade in and out and never blink.
    private static func sparkles(since start: Double, _ set: StageSet, _ context: GraphicsContext) {
        let age = (set.time - start) / 1.2
        guard age > 0, age < 1 else { return }
        for index in 0..<3 {
            let envelope = sin(age * .pi)
            let x = (scatter(index, 6010) - 0.5) * 34
            context.fill(
                .star(x, -rim - 22 - age * 20 - Double(index) * 6, outer: 5, inner: 1.8, points: 4),
                with: .color(Paint.gold.opacity(envelope)))
        }
    }

    private static func bootShape(_ color: Color, in context: GraphicsContext) {
        let shape = Path { path in
            path.move(to: CGPoint(x: -14, y: -52))
            path.addLine(to: CGPoint(x: 14, y: -52))
            path.addLine(to: CGPoint(x: 15, y: -20))
            path.addQuadCurve(to: CGPoint(x: 31, y: -13), control: CGPoint(x: 18, y: -17))
            path.addQuadCurve(to: CGPoint(x: 31, y: 0), control: CGPoint(x: 38, y: -6))
            path.addLine(to: CGPoint(x: -14, y: 0))
            path.closeSubpath()
        }
        context.paint(shape, color)
        context.paint(.box(-15, -5, 47, 5, round: 2), Paint.cocoa, outline: 1)
        context.paint(.box(-15.5, -rim, 31, 10, round: 4), Paint.snow, outline: 1.2)
        context.paint(.star(0, -33, outer: 6.5, inner: 2.8), Paint.gold, outline: 0.8)
        context.gloss(.box(-10, -44, 3, 20, round: 1.5), 0.25)
    }

    private static func treat(_ treat: Treat, in context: GraphicsContext) {
        switch treat {
        case .mandarin:
            context.ball(0, 0, 7, Paint.carrot)
            context.paint(.blob([(0, -6), (-4, -10), (1, -11), (5, -9)]), Paint.pine, outline: 0.8)
        case .walnut:
            context.ball(0, 0, 6, Paint.cookie)
            context.ink(.curve([(0, -6), (-1.5, 0), (0, 6)]), 0.9, Paint.crust)
            context.ink(.curve([(-3.5, -3), (-2.5, 0.5), (-3.5, 3.5)]), 0.7, Paint.crust)
        case .chocolate:
            // A Schoko-Nikolaus in gold foil, with a red mitre.
            context.paint(.box(-5.5, -14, 11, 24, round: 4), Paint.gold, outline: 1)
            context.paint(.polygon([(-5, -14), (0, -25), (5, -14)]), Paint.cranberry, outline: 1)
            context.fill(.oval(0, -10, 6, 5), with: .color(Paint.skin))
            context.paint(.box(-1, -2, 2, 9), Paint.cranberry, outline: 0)
            context.paint(.box(-3.5, 1, 7, 2), Paint.cranberry, outline: 0)
        case .rute:
            let twigs: [CGFloat] = [-12, -8, -3, 0, 3, 8, 12]
            for (index, spread) in twigs.enumerated() {
                let tip = CGPoint(x: spread * 1.5, y: -34 + abs(spread) * 0.5 - CGFloat(index % 2) * 3)
                let twig = Path.curve([(0, 4), (spread * 0.5, -14), (tip.x, tip.y)])
                context.ink(twig, 3.4, Paint.cocoa)
                context.ink(twig, 1.8, Color(hex: 0xE8D9B0))
                context.ink(.line([(tip.x, tip.y), (tip.x + spread * 0.25, tip.y - 5)]), 1.4, Color(hex: 0xE8D9B0))
            }
            context.paint(.box(-6, -5, 12, 5, round: 2), Paint.cranberry, outline: 1)
        }
    }

    // MARK: Nikolaus

    /// The hand's way from the side, to the sack, to the boot.
    private struct Reach {
        var hand = CGPoint(x: 27, y: -66)
        var held: Treat?
        var isWagging = false
    }

    private static let rest = CGPoint(x: 27, y: -66)
    private static let sack = CGPoint(x: 33, y: -132)
    private static let over = CGPoint(x: 50, y: -122)
    private static let raised = CGPoint(x: 31, y: -112)

    private static func lerp(_ from: CGPoint, _ to: CGPoint, _ amount: Double) -> CGPoint {
        CGPoint(x: from.x + (to.x - from.x) * amount, y: from.y + (to.y - from.y) * amount)
    }

    private static func reach(_ set: StageSet) -> Reach {
        guard set.time >= firstStop else { return Reach() }
        let index = min(bootCount - 1, Int((set.time - firstStop) / step))
        let time = set.time - arrival(index)
        let isLast = index == bootCount - 1
        var reach = Reach()
        let toSack = smooth(0, 0.3, time)
        let toBoot = smooth(0.4, 0.8, time)
        let back = smooth(1.0, 1.4, time)
        if time < 0.4 {
            reach.hand = lerp(rest, sack, toSack)
        } else if time < 1.0 {
            reach.hand = lerp(sack, over, toBoot)
        } else if isLast {
            let lift = smooth(1.0, finger + 0.3, time)
            let lower = smooth(finger + 1.3, finger + 1.6, time)
            reach.hand = lerp(lerp(over, raised, lift), rest, lower)
            reach.isWagging = lift > 0.99 && lower < 0.01
        } else {
            reach.hand = lerp(over, rest, back)
        }
        if time > 0.3, time < 0.85 { reach.held = loads[index][0].treat }
        return reach
    }

    private static let skirt = Color(hex: 0xC8202F)
    private static let sackCloth = Color(hex: 0xB98B55)

    private static func bishop(_ set: StageSet, _ context: GraphicsContext) {
        let x = bishopX(set)
        let speed = abs(bishopX(at(set, set.time + 0.03)) - bishopX(at(set, set.time - 0.03)))
        let isWalking = speed > 0.5
        let phase = Double(x * .pi / 50)
        let state = reach(set)
        let isStern = state.isWagging
        let isLooking = set.time > firstStop && !isStern && x < set.size.width

        var figure = context
        figure.translateBy(x: x, y: set.ground - (isWalking ? CGFloat(abs(sin(phase))) * 3 : 0))
        figure.scaleBy(x: bishopScale, y: bishopScale)
        figure.rotate(by: .radians(isWalking ? sin(phase) * 0.035 : 0))

        figure.paint(
            .blob([(6, -60), (2, -95), (14, -128), (30, -134), (46, -120), (48, -90), (40, -62)]), sackCloth)
        figure.ink(.curve([(18, -110), (24, -92), (22, -74)]), 1, Paint.crust)
        figure.ink(.curve([(36, -112), (40, -96), (36, -78)]), 1, Paint.crust)
        figure.paint(.blob([(25, -131), (30, -142), (36, -131)]), sackCloth, outline: 1.2)
        figure.ink(.line([(24, -133), (37, -133)]), 2.6, Paint.cranberry)

        robe(in: figure)
        if isWalking {
            for side in [-1.0, 1] {
                let lift = max(0, CGFloat(sin(phase + (side > 0 ? 0 : .pi)))) * 3
                figure.paint(.oval(side * 11, -2 - lift, 17, 8), Paint.ink, outline: 1)
            }
        }
        staff(in: figure)
        arm(state, in: figure, phase: phase, isWalking: isWalking, set)
        head(gaze: isLooking ? 1 : 0, isStern: isStern, in: figure)
    }

    private static func robe(in context: GraphicsContext) {
        context.paint(
            .blob([(-14, -112), (14, -112), (23, -70), (32, -4), (0, 2), (-32, -4), (-23, -70)]), skirt)
        context.paint(
            .polygon([(-30.5, -13), (30.5, -13), (32, -2), (-32, -2)]), Paint.snow, outline: 1.2)
        context.ink(.line([(-30, -15), (30, -15)]), 2.2, Paint.gold)
        context.paint(.box(-4, -106, 8, 92, round: 2), Paint.gold, outline: 1.2)
        for y in [-92.0, -66, -40] { context.ink(.line([(-4, y), (4, y)]), 1.2, Paint.amber) }
        context.paint(.oval(0, -108, 38, 11), Paint.gold, outline: 1.3)
    }

    private static func staff(in context: GraphicsContext) {
        context.tube(.line([(-27, 0), (-27, -192)]), 4, Paint.gold, edge: 6.5)
        context.tube(
            .curve([(-27, -192), (-27, -204), (-19, -209), (-12, -203), (-14, -194)]), 4, Paint.gold, edge: 6.5)
        context.ball(-27, -66, 5.5, Paint.snow, outline: 1.2)
        context.tube(.curve([(-16, -106), (-24, -86), (-27, -68)]), 10, skirt, edge: 13)
        context.ball(-27, -66, 5.5, Paint.snow, outline: 1.2)
    }

    private static func arm(
        _ state: Reach, in context: GraphicsContext, phase: Double, isWalking: Bool, _ set: StageSet
    ) {
        var hand = state.hand
        if isWalking, state.held == nil { hand.y += CGFloat(sin(phase)) * 3 }
        let shoulder = CGPoint(x: 16, y: -106)
        let elbow = CGPoint(x: (shoulder.x + hand.x) / 2 + 5, y: (shoulder.y + hand.y) / 2 + 9)
        context.tube(.curve([(shoulder.x, shoulder.y), (elbow.x, elbow.y), (hand.x, hand.y)]), 10, skirt, edge: 13)
        if let held = state.held {
            var item = context
            item.translateBy(x: hand.x, y: hand.y - 4)
            item.scaleBy(x: bootScale / bishopScale, y: bootScale / bishopScale)
            treat(held, in: item)
        }
        context.ball(hand.x, hand.y, 5.5, Paint.snow, outline: 1.2)
        if state.isWagging {
            var point = context
            point.translateBy(x: hand.x, y: hand.y)
            point.rotate(by: .radians(sin(set.time * 14) * 0.3))
            point.tube(.line([(0, -3), (0, -16)]), 4, Paint.snow, edge: 6.5)
        }
    }

    private static func head(gaze: CGFloat, isStern: Bool, in context: GraphicsContext) {
        for side in [-1.0, 1] {
            context.paint(.blob([(side * 17, -142), (side * 25, -124), (side * 20, -108), (side * 13, -126)]), skirt)
            context.paint(.circle(side * 15, -124, 7), Paint.snow, outline: 1.2)
        }
        context.paint(.oval(0, -124, 30, 32), Paint.skin)
        for side in [-1.0, 1] {
            context.fill(.circle(side * 9.5, -120, 3.6), with: .color(Paint.blush.opacity(0.55)))
            if isStern {
                context.ink(.line([(side * 9.5, -126.5), (side * 3.5, -126.5)]), 2)
            } else {
                context.fill(.circle(side * 6.5 + gaze * 1.5, -126.5, 2.3), with: .color(Paint.ink))
                context.fill(.circle(side * 6.5 + gaze * 1.5 - 0.8, -127.5, 0.8), with: .color(.white))
            }
            let slant: CGFloat = isStern ? 4 : 0
            context.paint(
                .blob([
                    (side * 11, -132 - slant * side * 0.5), (side * 6.5, -134), (side * 1.5, -132 + slant * side * 0.5),
                    (side * 6.5, -130),
                ]), Paint.snow, outline: 0.9)
        }
        context.ball(0, -121.5, 4.2, Paint.blush, outline: 1)
        context.paint(
            .blob([(-14, -118), (-17, -102), (-11, -82), (0, -68), (11, -82), (17, -102), (14, -118), (0, -112)]),
            Paint.snow, outline: 1.3)
        if isStern {
            context.ink(.line([(-3, -108), (3, -108)]), 1.6, Paint.wine)
        } else {
            context.fill(.oval(0, -109, 6, 4), with: .color(Paint.blush))
        }
        context.paint(
            .blob([(-13, -117), (-6, -121), (0, -118), (6, -121), (13, -117), (8, -111), (0, -114), (-8, -111)]),
            Paint.snow, outline: 1.1)

        // The mitre: red with gold bands and a gold cross.
        context.paint(
            .blob([(-17, -142), (-16, -160), (0, -188), (16, -160), (17, -142)]), skirt)
        context.paint(.box(-18.5, -143, 37, 9, round: 3), Paint.gold, outline: 1.3)
        context.paint(.box(-2, -178, 4, 24, round: 1), Paint.gold, outline: 0.9)
        context.paint(.box(-8, -170, 16, 4, round: 1), Paint.gold, outline: 0.9)
    }
}
