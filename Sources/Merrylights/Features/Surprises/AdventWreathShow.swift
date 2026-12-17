import MerryCore
import SwiftUI

/// Adventskranz: a wreath with four candles, one lit for each Advent Sunday so far (`set.adventSundays`). An elf with a
/// very long match lights them from left to right and walks off. The wreath burns alone for a while and then sinks.
enum AdventWreathShow: SurpriseShow {
    static let stills = [(name: "advent-wreath", time: 5.6), (name: "advent-wreath-2", time: 10.6)]

    static func emblem(_ box: GraphicsContext) {
        box.tube(.oval(32, 50, 46, 16), 9, Paint.pine, edge: 12)
        for (index, x) in [14.0, 24, 40, 50].enumerated() {
            let base: CGFloat = index.isMultiple(of: 3) ? 48 : 44
            box.paint(.box(x - 4, base - 22, 8, 22, round: 1.5), Paint.cranberry, outline: 1.2)
            if index < 3 { flame(at: CGPoint(x: x, y: base - 23), scale: 0.3, sway: 0, in: box) }
        }
        bow(at: CGPoint(x: 32, y: 58), scale: 0.3, in: box)
    }

    private static let rises = 0.3
    private static let risen = 1.9
    private static let elfArrives = 3.1
    private static let matchStruck = 2.5
    private static let firstLight = 3.4
    private static let lightGap = 1.0
    private static let elfLeaves = 8.4
    private static let elfGone = 10.4
    private static let sinks = 11.6

    /// The middle of the ring above the bottom edge, and how far below the edge the wreath hides.
    private static let height: CGFloat = 100
    private static let hidingDepth: CGFloat = 480
    private static let ring = CGSize(width: 190, height: 58)
    private static let band: CGFloat = 48
    private static let candleGap: CGFloat = 100
    private static let candleSize = CGSize(width: 34, height: 118)
    private static let matchLength: CGFloat = 170
    private static let salt = 4100

    private static func candleX(_ index: Int) -> CGFloat { (CGFloat(index) - 1.5) * candleGap }

    /// Candles stand on the back half of the ring.
    private static func baseY(_ index: Int) -> CGFloat {
        let ratio = candleX(index) / ring.width
        return -ring.height * (1 - ratio * ratio).squareRoot()
    }

    private static func litTime(_ index: Int) -> Double { firstLight + lightGap * Double(index) }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let lit = min(max(set.adventSundays, 0), 4)
        var stage = context
        if set.isMirrored {
            stage.translateBy(x: set.size.width, y: 0)
            stage.scaleBy(x: -1, y: 1)
        }
        let home = CGPoint(x: set.size.width / 2, y: set.ground - height)
        let lift = (1 - set.ease(rises, risen) + set.ease(sinks, set.duration - 0.4)) * hidingDepth
        var wreath = stage
        wreath.translateBy(x: home.x, y: home.y + lift)
        drawRing(wreath)
        for index in 0..<4 { candle(index, in: wreath) }
        decorations(wreath)
        for index in 0..<lit {
            let strength = set.ease(litTime(index), litTime(index) + 0.7)
            let top = CGPoint(x: candleX(index), y: baseY(index) - candleSize.height - 2)
            // The shape sways, the light stays the same.
            let sway = 3.5 * sin(set.time * 2.1 + Double(index) * 1.7)
            let light = CGPoint(x: top.x, y: top.y - 18)
            wreath.glow(at: light, radius: 135, color: Color(hex: 0xFFB04A), strength: 0.9 * strength)
            flame(at: top, scale: 1.1 * strength, sway: sway, in: wreath)
        }
        guard set.time > risen - 0.4, set.time < elfGone else { return }
        elf(set, home: home, lit: lit, in: stage)
    }

    // MARK: Wreath

    private static func drawRing(_ context: GraphicsContext) {
        let path = Path.oval(0, 0, ring.width * 2, ring.height * 2)
        context.ink(path, band + 5)
        context.ink(path, band, Paint.forest)
        context.ink(path, band - 14, Paint.pine)
        let colors = [Paint.pine, Paint.forest.lighter(0.1), Paint.pine.lighter(0.12)]
        for index in 0..<56 {
            let angle = (Double(index) + scatter(index, salt) * 0.8) / 56 * 2 * .pi
            let (cosine, sine) = (cos(angle), sin(angle))
            let normal = unit(ring.height * cosine, ring.width * sine)
            let tangent = unit(-ring.width * sine, ring.height * cosine)
            let side: CGFloat = index.isMultiple(of: 2) ? 1 : -1
            let offset = side * (9 + scatter(index, salt + 1) * 11)
            let start = CGPoint(x: ring.width * cosine + normal.x * offset, y: ring.height * sine + normal.y * offset)
            let length = 15 + scatter(index, salt + 2) * 12
            let lean: CGFloat = index.isMultiple(of: 3) ? -1 : 1
            let end = CGPoint(
                x: start.x + tangent.x * length * lean + normal.x * side * 7,
                y: start.y + tangent.y * length * lean + normal.y * side * 7)
            let sprig = Path.line([(start.x, start.y), (end.x, end.y)])
            context.ink(sprig, 8.5, Paint.forest.darker(0.25))
            context.ink(sprig, 5.2, colors[index % colors.count])
        }
    }

    private static func unit(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        let length = max(hypot(x, y), 0.001)
        return CGPoint(x: x / length, y: y / length)
    }

    private static func candle(_ index: Int, in context: GraphicsContext) {
        let (x, base) = (candleX(index), baseY(index))
        let (width, height) = (candleSize.width, candleSize.height)
        context.paint(.box(x - width / 2 - 5, base - 8, width + 10, 14, round: 5), Paint.gold)
        context.paint(.box(x - width / 2, base - height, width, height - 4, round: 3), Paint.cranberry)
        context.gloss(.box(x - width / 2 + 5, base - height + 14, 5, height - 40, round: 2.5), 0.3)
        context.paint(.oval(x, base - height, width, 11), Paint.cranberry.lighter(0.3), outline: 1.2)
        let drip = Path.blob([(x + 6, base - height + 3), (x + 12, base - height + 8), (x + 10, base - height + 24)])
        context.paint(drip, Paint.cranberry.lighter(0.4), outline: 1)
        context.ink(.line([(x, base - height - 1), (x, base - height + 3)]), 2.2)
        // A tuft of fir around the foot.
        for tuft in 0..<5 {
            let lean = (CGFloat(tuft) - 2) * 9
            let path = Path.line([(x + lean * 0.4, base + 2), (x + lean, base - 16 - CGFloat(tuft % 2) * 5)])
            context.ink(path, 8.5, Paint.forest.darker(0.25))
            context.ink(path, 5.2, tuft.isMultiple(of: 2) ? Paint.pine : Paint.forest.lighter(0.1))
        }
    }

    private static func decorations(_ context: GraphicsContext) {
        for (index, angle) in [0.35, 1.25, 1.9, 2.8, 3.55, 4.1, 5.1, 5.75].enumerated() {
            let point = CGPoint(x: ring.width * cos(angle), y: ring.height * sin(angle))
            if index.isMultiple(of: 2) {
                cone(at: point, angle: angle * 1.7, in: context)
            } else {
                berries(at: point, in: context)
            }
        }
        for (x, y, size) in [(-158.0, 33.0, 0.8), (0, 58, 1.15), (158, 33, 0.8)] {
            bow(at: CGPoint(x: x, y: y), scale: size, in: context)
        }
    }

    private static func cone(at point: CGPoint, angle: Double, in context: GraphicsContext) {
        var cone = context
        cone.translateBy(x: point.x, y: point.y)
        cone.rotate(by: .radians(angle))
        cone.paint(.oval(0, 0, 18, 28), Paint.crust)
        for row in 0..<4 {
            let y = -9 + CGFloat(row) * 6
            cone.ink(.curve([(-6, y - 1), (0, y + 3), (6, y - 1)]), 1.4, Paint.cocoa)
        }
    }

    private static func berries(at point: CGPoint, in context: GraphicsContext) {
        for (dx, dy) in [(-6.0, 3.0), (6, 2), (0, -6)] {
            context.ball(point.x + dx, point.y + dy, 5.5, Paint.cranberry, outline: 1.1)
        }
    }

    private static func bow(at point: CGPoint, scale: CGFloat, in context: GraphicsContext) {
        var bow = context
        bow.translateBy(x: point.x, y: point.y)
        bow.scaleBy(x: scale, y: scale)
        bow.paint(.polygon([(-4, 4), (-20, 38), (-10, 34), (-4, 44), (5, 8)]), Paint.cranberry)
        bow.paint(.polygon([(4, 4), (20, 38), (10, 34), (4, 44), (-5, 8)]), Paint.cranberry)
        for side in [-1.0, 1.0] {
            let loop = Path.blob([
                (side * 4, 0), (side * 18, -15), (side * 36, -14), (side * 38, 2), (side * 30, 15), (side * 16, 12),
            ])
            bow.paint(loop, Paint.cranberry)
            bow.ink(.curve([(side * 9, 0), (side * 21, -6), (side * 31, -2)]), 1.5, Paint.wine)
        }
        bow.ball(0, 0, 7, Paint.cranberry)
    }

    /// A small teardrop. Its tip sways to one side, and it never changes brightness.
    private static func flame(at point: CGPoint, scale: CGFloat, sway: CGFloat, in context: GraphicsContext) {
        guard scale > 0.01 else { return }
        var flame = context
        flame.translateBy(x: point.x, y: point.y)
        flame.scaleBy(x: scale, y: scale)
        let outer = Path.blob([(0, 4), (-9, -6), (-8, -22), (sway, -46), (8, -22), (9, -6)])
        flame.fill(
            outer,
            with: .linearGradient(
                Gradient(colors: [Paint.gold, Paint.carrot]), startPoint: CGPoint(x: 0, y: -46),
                endPoint: CGPoint(x: 0, y: 4)))
        flame.ink(outer, 1.4, Paint.amber)
        flame.fill(
            .blob([(0, 3), (-5, -5), (-4, -16), (sway * 0.6, -30), (4, -16), (5, -5)]),
            with: .color(Color(hex: 0xFFF1B8)))
        flame.fill(.oval(0, -4, 5, 9), with: .color(.white))
    }

    // MARK: Elf

    /// 0 to 1 with a soft start and stop, for a time that isn't `set.time`.
    private static func smooth(_ start: Double, _ end: Double, at time: Double) -> Double {
        let value = min(1, max(0, (time - start) / (end - start)))
        return value * value * (3 - 2 * value)
    }

    /// The step of the elf from candle to candle: 0 at the first, 3 at the last, with a pause at each one.
    private static func place(lit: Int, at time: Double) -> Double {
        let steps = (time - firstLight - 0.3) / lightGap
        guard steps > 0 else { return 0 }
        let whole = steps.rounded(.down)
        return min(Double(max(lit - 1, 0)), whole + smooth(0, 0.5, at: steps - whole))
    }

    private static func elfX(_ set: StageSet, home: CGPoint, lit: Int, at time: Double) -> CGFloat {
        func stand(_ place: Double) -> CGFloat { home.x + candleX(0) - 78 + CGFloat(place) * candleGap }
        if time < elfArrives { return -90 + (stand(0) + 90) * smooth(risen, elfArrives, at: time) }
        let here = stand(place(lit: lit, at: time))
        return here + (set.size.width + 120 - here) * smooth(elfLeaves, elfGone, at: time)
    }

    private static func elf(_ set: StageSet, home: CGPoint, lit: Int, in context: GraphicsContext) {
        let x = elfX(set, home: home, lit: lit, at: set.time)
        let speed = abs(x - elfX(set, home: home, lit: lit, at: set.time - 0.05)) / 0.05
        let walking = min(1, speed / 90)
        let phase = Double(x) / 14
        let lastLit = litTime(max(lit - 1, 0))
        let cheer = set.ease(lastLit + 0.7, lastLit + 1.1)
        let bob = abs(sin(phase)) * 4 * walking + abs(sin(set.time * 7)) * 7 * cheer * (set.time < elfLeaves ? 1 : 0)
        let feet = CGPoint(x: x, y: set.ground - 6 - bob)
        var elf = context
        elf.translateBy(x: feet.x, y: feet.y)

        let swing = sin(phase) * 9 * walking
        for (side, offset) in [(-1.0, 1.0), (1.0, -1.0)] {
            elf.tube(
                .curve([(side * 6, -38), (side * 8, -22), (side * 8 + swing * offset, -8)]), 9, Paint.cranberry,
                edge: 12)
            elf.paint(
                .blob([
                    (side * 8 + swing * offset - 7, -10), (side * 8 + swing * offset + 14, -5),
                    (side * 8 + swing * offset + 18, -12), (side * 8 + swing * offset + 8, 1),
                    (side * 8 + swing * offset - 7, 1),
                ]), Paint.crust, outline: 1.2)
        }
        elf.paint(.blob([(-15, -84), (-20, -56), (-14, -34), (14, -34), (20, -56), (15, -84)]), Paint.pine)
        elf.paint(.box(-17, -50, 34, 7, round: 2), Paint.crust, outline: 1.2)
        elf.paint(.box(-4.5, -51, 9, 9, round: 1), Paint.gold, outline: 1.2)
        elf.paint(
            .polygon([(-17, -34), (-11, -26), (-5, -34), (0, -26), (5, -34), (11, -26), (17, -34)]), Paint.cranberry,
            outline: 1.2)

        // The arm with the match follows the wick, then waves.
        let shoulder = CGPoint(x: 12, y: -76)
        let wick = wickPosition(set, home: home, lit: lit)
        let aim = unit(wick.x - feet.x - shoulder.x, wick.y - feet.y - shoulder.y)
        let aimHand = CGPoint(x: shoulder.x + aim.x * 36, y: shoulder.y + aim.y * 36)
        let wave = sin(set.time * 8) * 7
        let cheerHand = CGPoint(x: 30 + wave, y: -112)
        let hand = CGPoint(
            x: aimHand.x + (cheerHand.x - aimHand.x) * cheer, y: aimHand.y + (cheerHand.y - aimHand.y) * cheer)
        let rest = CGPoint(x: hand.x + 4, y: hand.y - 52)
        let reach = min(matchLength, hypot(wick.x - feet.x - hand.x, wick.y - feet.y - hand.y))
        let tip = CGPoint(x: hand.x + aim.x * reach, y: hand.y + aim.y * reach)
        let end = CGPoint(x: tip.x + (rest.x - tip.x) * cheer, y: tip.y + (rest.y - tip.y) * cheer)
        let direction = unit(end.x - hand.x, end.y - hand.y)
        // The other arm hangs and joins the cheer.
        let free = CGPoint(x: -22 - 4 * cheer, y: -52 - 56 * cheer + wave * cheer)
        elf.tube(.curve([(-12, -76), (-20, -66 + cheer * -16), (free.x, free.y)]), 6.5, Paint.pine, edge: 9.5)
        elf.ball(free.x, free.y, 4.8, Paint.skin, outline: 1.2)
        elf.picture(at: CGPoint(x: 0, y: -98), size: 74) {
            CharmArt.draw(
                .elf, variant: 0, isLit: cheer > 0.5 || set.time.truncatingRemainder(dividingBy: 3) < 0.15, in: $0)
        }
        elf.tube(
            .line([(hand.x - direction.x * 14, hand.y - direction.y * 14), (end.x, end.y)]), 3.2, Paint.cookie,
            edge: 5.2)
        elf.ball(end.x, end.y, 3.6, Paint.wine, outline: 1)
        elf.tube(
            .curve([
                (shoulder.x, shoulder.y), ((shoulder.x + hand.x) / 2 + 2, (shoulder.y + hand.y) / 2 + 4),
                (hand.x, hand.y),
            ]), 6.5, Paint.pine, edge: 9.5)
        elf.ball(hand.x, hand.y, 4.8, Paint.skin, outline: 1.2)

        matchFlame(set, at: end, lit: lit, in: elf)
    }

    /// Where the match goes next, in the coordinates of the screen. The wick the elf aims at changes smoothly.
    private static func wickPosition(_ set: StageSet, home: CGPoint, lit: Int) -> CGPoint {
        let step = place(lit: lit, at: set.time)
        let index = min(Int(step), 3)
        let next = min(index + 1, 3)
        let mix = CGFloat(step - Double(index))
        func wick(_ index: Int) -> CGPoint {
            CGPoint(x: home.x + candleX(index), y: home.y + baseY(index) - candleSize.height)
        }
        let (from, to) = (wick(index), wick(next))
        return CGPoint(x: from.x + (to.x - from.x) * mix, y: from.y + (to.y - from.y) * mix)
    }

    /// The match burns from when the elf strikes it until the last candle is lit, and ends in a wisp of smoke.
    private static func matchFlame(_ set: StageSet, at tip: CGPoint, lit: Int, in context: GraphicsContext) {
        let out = litTime(max(lit - 1, 0)) + 0.7
        let size = set.ease(matchStruck, matchStruck + 0.4) * (1 - set.ease(out, out + 0.15))
        flame(at: CGPoint(x: tip.x, y: tip.y - 3), scale: 0.38 * size, sway: 1.5 * sin(set.time * 9), in: context)
        guard set.time > out, set.time < out + 1 else { return }
        let age = set.time - out
        for index in 0..<4 {
            let rise = age * 36 + Double(index) * 6
            context.fill(
                .circle(tip.x + sin(age * 6 + Double(index)) * 5, tip.y - 6 - rise, 3 + age * 5 + Double(index)),
                with: .color(.gray.opacity(0.45 * (1 - age))))
        }
    }
}
