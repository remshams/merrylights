import MerryCore
import SwiftUI

/// The Christkind glides across on a gentle wave, rings the Bescherung bell, and a few presents float down.
enum ChristkindShow: SurpriseShow {
    static let stills = [(name: "christkind", time: 5.6), (name: "christkind-2", time: 8.4)]

    static func emblem(_ box: GraphicsContext) {
        var angel = box
        angel.translateBy(x: 32, y: 36)
        angel.scaleBy(x: 0.5, y: 0.5)
        figure(swing: 0, flap: 0, in: angel)
    }

    private static let arrives = 3.6
    private static let rings = 3.9
    private static let leaves = 7.8
    private static let scale: CGFloat = 2.6
    private static let sparkleLife = 2.0
    private static let sparklesPerSecond = 10.0
    /// Where the bell hangs from, in the figure's own points.
    private static let hand = CGPoint(x: 37, y: -24)

    private struct Present {
        let variant: Int
        let size: CGFloat
        /// Where it lands, in screen points from the middle.
        let landing: CGFloat
        let released: Double
    }

    private static let presents = [
        Present(variant: 0, size: 78, landing: -210, released: 5.0),
        Present(variant: 2, size: 88, landing: -70, released: 5.6),
        Present(variant: 1, size: 74, landing: 80, released: 6.2),
        Present(variant: 3, size: 84, landing: 220, released: 6.8),
    ]
    private static let drift = 4.4
    private static let lingers = 11.0

    private static func progress(_ start: Double, _ end: Double, _ time: Double) -> Double {
        min(1, max(0, (time - start) / (end - start)))
    }

    private static func smooth(_ start: Double, _ end: Double, _ time: Double) -> Double {
        let value = progress(start, end, time)
        return value * value * (3 - 2 * value)
    }

    /// Where she is at a time: in from one side, hovering over the middle, out on the other. A pure function of the
    /// time, so the sparkles can ask where she was.
    private static func position(_ set: StageSet, at time: Double) -> CGPoint {
        let middle = set.size.width / 2
        let x: CGFloat
        switch time {
        case ..<arrives: x = -220 + (middle + 220) * (1 - pow(1 - progress(0, arrives, time), 2))
        case ..<leaves: x = middle + 16 * sin((time - arrives) * 0.8)
        default:
            let leaving = progress(leaves, set.duration - 0.2, time)
            x = middle + (set.size.width + 220 - middle) * leaving * leaving
        }
        return CGPoint(x: x, y: set.size.height * 0.3 + sin(time * 1.6) * 22)
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        var stage = context
        if set.isMirrored {
            stage.translateBy(x: set.size.width, y: 0)
            stage.scaleBy(x: -1, y: 1)
        }
        let spot = position(set, at: set.time)
        sparkles(set, stage)
        for present in presents { floating(present, set, stage) }

        let ringing = set.time > rings && set.time < leaves
        let swing = ringing ? sin((set.time - rings) * 15.7) * 0.45 * smooth(rings, rings + 0.3, set.time) : 0
        let glow = 0.5 + 0.08 * sin(set.time * 2.4)
        stage.glow(at: CGPoint(x: spot.x, y: spot.y - 10), radius: 210, color: Paint.gold, strength: glow)

        var angel = stage
        angel.translateBy(x: spot.x, y: spot.y)
        angel.rotate(by: .radians(cos(set.time * 1.6) * 0.06))
        angel.scaleBy(x: scale, y: scale)
        figure(swing: swing, flap: sin(set.time * 2.6), in: angel)

        if ringing {
            let bell = CGPoint(x: spot.x + hand.x * scale, y: spot.y + (hand.y + 20) * scale)
            soundRings(since: rings, at: bell, set, stage)
            notes(since: rings, at: bell, set, stage)
        }
    }

    // MARK: Sparkles and sound

    /// Calm gold sparkles that fade in and out where she has been, and drift down.
    private static func sparkles(_ set: StageSet, _ context: GraphicsContext) {
        let newest = Int(set.time * sparklesPerSecond)
        let oldest = max(0, newest - Int(sparkleLife * sparklesPerSecond))
        for index in oldest...newest {
            let born = Double(index) / sparklesPerSecond
            let age = (set.time - born) / sparkleLife
            guard age >= 0, age < 1, born < set.duration - 0.5 else { continue }
            let spot = position(set, at: born)
            let envelope = pow(sin(age * .pi), 1.5)
            let x = spot.x + (scatter(index, 6510) - 0.5) * 110
            let y = spot.y + 20 + (scatter(index, 6511) - 0.5) * 90 + age * 70
            let size = 7 + scatter(index, 6512) * 9
            context.fill(
                .star(x, y, outer: size, inner: size * 0.3, points: 4),
                with: .color((index.isMultiple(of: 3) ? Color.white : Paint.gold).opacity(envelope * 0.9)))
        }
    }

    /// Arcs that spread from the bell. They fade in and out as they grow.
    private static func soundRings(since start: Double, at bell: CGPoint, _ set: StageSet, _ context: GraphicsContext) {
        let life = 0.9
        for index in 0..<3 {
            let age = ((set.time - start) / life + Double(index) / 3).truncatingRemainder(dividingBy: 1)
            let radius = 44 + age * 150
            let envelope = sin(age * .pi) * smooth(start, start + 0.4, set.time)
            for side in [-1.0, 1] {
                let center = side > 0 ? 0.0 : Double.pi
                var arc = Path()
                arc.addArc(
                    center: bell, radius: radius, startAngle: .radians(center - 0.7), endAngle: .radians(center + 0.7),
                    clockwise: false)
                context.stroke(
                    arc, with: .color(Paint.gold.opacity(0.9 * envelope)),
                    style: StrokeStyle(lineWidth: 7 - age * 3, lineCap: .round))
            }
        }
    }

    private static func notes(since start: Double, at bell: CGPoint, _ set: StageSet, _ context: GraphicsContext) {
        let life = 1.8
        for index in 0..<5 {
            let age = ((set.time - start) / life + Double(index) / 5).truncatingRemainder(dividingBy: 1)
            let cycle = Int((set.time - start) / life + Double(index) / 5)
            let angle = -Double.pi / 2 + (scatter(index + cycle * 5, 6520) - 0.5) * 2.4
            let distance = 40 + age * 120
            var note = context
            note.opacity = sin(age * .pi) * smooth(start, start + 0.4, set.time)
            note.translateBy(
                x: bell.x + CGFloat(cos(angle) * distance) + CGFloat(sin(age * 6 + Double(index)) * 8),
                y: bell.y + CGFloat(sin(angle) * distance))
            note.scaleBy(x: 2, y: 2)
            let color = index.isMultiple(of: 2) ? Paint.gold : Paint.snow
            note.ink(.line([(4, 0), (4, -16)]), 2.6, Paint.ink)
            note.ink(.line([(4, 0), (4, -16)]), 1.2, color)
            note.ink(.curve([(4, -16), (9, -12), (10, -7)]), 2.6, Paint.ink)
            note.ink(.curve([(4, -16), (9, -12), (10, -7)]), 1.2, color)
            note.paint(.oval(0, 0, 9, 7), color, outline: 1)
        }
    }

    // MARK: Presents

    private static func floating(_ present: Present, _ set: StageSet, _ context: GraphicsContext) {
        let age = set.time - present.released
        guard age > 0 else { return }
        let from = position(set, at: present.released)
        let start = CGPoint(x: from.x + hand.x * scale, y: from.y + (hand.y + 30) * scale)
        let landing = CGPoint(
            x: set.size.width / 2 + present.landing, y: set.ground - 34 - present.size / 2)
        let fall = smooth(0, drift, age)
        // The sway dies down as the present settles on the ground.
        let sway = sin(age * 2.2 + Double(present.variant)) * (1 - fall)
        let opacity = 1 - progress(lingers, lingers + 0.9, set.time)
        guard opacity > 0 else { return }
        var picture = context
        picture.opacity = opacity
        let size = present.size * CGFloat(smooth(0, 0.4, age))
        picture.picture(
            at: CGPoint(
                x: start.x + (landing.x - start.x) * fall + sway * 26,
                y: start.y + (landing.y - start.y) * fall),
            size: size, angle: sway * 0.3
        ) { CharmArt.draw(.present, variant: present.variant, isLit: true, in: $0) }
        // Two small sparkles keep it company while it floats.
        guard fall < 1 else { return }
        for index in 0..<2 {
            let phase = age * 1.3 + Double(index) * 0.5
            let envelope = pow(sin((phase.truncatingRemainder(dividingBy: 1)) * .pi), 2)
            let x = start.x + (landing.x - start.x) * fall + (index == 0 ? -1 : 1) * present.size * 0.7
            let y = start.y + (landing.y - start.y) * fall - present.size * 0.5 + CGFloat(index) * 30
            picture.fill(
                .star(x, y, outer: 8, inner: 2.6, points: 4), with: .color(Paint.gold.opacity(envelope * opacity)))
        }
    }

    // MARK: The Christkind

    private static let hair = Color(hex: 0xF2B63A)
    private static let wing = Color(hex: 0xFFD36B)

    /// Draws her facing the front, with the middle of her chest at the origin. `swing` rings the bell.
    private static func figure(swing: Double, flap: Double, in context: GraphicsContext) {
        for side in [-1.0, 1] { wings(side, flap: flap, in: context) }
        robe(in: context)
        arms(swing: swing, in: context)
        head(in: context)
    }

    private static func wings(_ side: CGFloat, flap: Double, in context: GraphicsContext) {
        var wing = context
        wing.translateBy(x: side * 8, y: -8)
        wing.rotate(by: .radians(flap * 0.1 * Double(side)))
        wing.scaleBy(x: side, y: 1)
        wing.paint(
            .blob([(0, 0), (22, -32), (44, -46), (56, -36), (50, -14), (36, 6), (12, 14)]), Self.wing)
        wing.paint(
            .blob([(6, -2), (24, -22), (40, -32), (44, -20), (32, -2), (14, 6)]), Paint.warm, outline: 0)
        for tip in [(52.0, -34.0), (46, -18), (38, -2)] {
            wing.ink(.curve([(10, -4), (tip.0 * 0.6, tip.1 * 0.6), (tip.0, tip.1)]), 1.1, Paint.amber)
        }
    }

    private static func robe(in context: GraphicsContext) {
        context.paint(
            .blob([(-10, -14), (10, -14), (18, 10), (27, 44), (12, 54), (0, 49), (-12, 54), (-27, 44), (-18, 10)]),
            Paint.snow)
        context.ink(
            .curve([(-27, 44), (-20, 50), (-12, 54), (-6, 50), (0, 49), (6, 50), (12, 54), (20, 50), (27, 44)]), 3.2,
            Paint.gold)
        context.paint(.box(-12, 1, 24, 5, round: 2), Paint.gold, outline: 1.1)
        for (x, y, size) in [(-10.0, 24.0, 4.0), (9, 32, 3.4), (-2, 40, 3.0)] {
            context.fill(.star(x, y, outer: size, inner: size * 0.4), with: .color(Paint.gold))
        }
        context.paint(.oval(0, -14, 22, 7), Paint.gold, outline: 1.1)
    }

    private static func arms(swing: Double, in context: GraphicsContext) {
        context.tube(.curve([(-9, -11), (-20, 0), (-24, 12)]), 8, Paint.snow, edge: 11)
        context.paint(.box(-28, 9, 9, 4, round: 2), Paint.gold, outline: 1)
        context.ball(-24, 16, 4.3, Paint.skin, outline: 1.1)

        context.tube(.curve([(9, -11), (24, -18), (hand.x, hand.y)]), 8, Paint.snow, edge: 11)
        var bell = context
        bell.translateBy(x: hand.x, y: hand.y)
        bell.rotate(by: .radians(swing))
        bell.ink(.line([(0, 0), (0, 3)]), 2.2)
        bell.paint(
            .blob([(0, 3), (-7, 7), (-10, 19), (-15, 30), (0, 33), (15, 30), (10, 19), (7, 7)]), Paint.gold,
            outline: 1.3)
        bell.paint(.box(-16, 29, 32, 5, round: 2.5), Paint.amber, outline: 1.1)
        bell.ball(CGFloat(swing * 6), 38, 3.4, Paint.amber, outline: 1)
        bell.gloss(.box(-6, 9, 2.5, 13, round: 1.2), 0.45)
        context.ball(hand.x, hand.y, 4.4, Paint.skin, outline: 1.1)
    }

    private static func head(in context: GraphicsContext) {
        let center = CGPoint(x: 0, y: -34)
        // Curls ring the face and fall to the shoulders.
        for index in 0..<11 {
            let angle = Double(index) / 10 * 1.5 * .pi + .pi * 0.75
            context.paint(
                .circle(center.x + CGFloat(cos(angle)) * 14, center.y + CGFloat(sin(angle)) * 14, 6), hair,
                outline: 0.9)
        }
        for (x, y) in [(-15.0, -16.0), (15, -16), (-12, -8), (12, -8)] {
            context.paint(.circle(x, y, 5), hair, outline: 0.9)
        }
        context.paint(.oval(center.x, center.y, 24, 24), Paint.skin)
        for x in [-8.5, -4.5, 0, 4.5, 8.5] {
            context.paint(.circle(x, center.y - 11 + abs(x) * 0.15, 4.2), hair, outline: 0.8)
        }
        for side in [-1.0, 1] {
            context.fill(.circle(side * 8, center.y + 4.5, 3.4), with: .color(Paint.blush.opacity(0.6)))
        }
        context.eyes(0, center.y + 0.5, apart: 10, size: 2.2)
        context.smile(0, center.y + 6, width: 6, depth: 2.4, line: 1.2)

        context.paint(
            .polygon([(-8, -48), (-9, -57), (-4.5, -52), (0, -59), (4.5, -52), (9, -57), (8, -48)]), Paint.gold,
            outline: 1.1)
        context.ball(0, -52, 1.8, Paint.cranberry, outline: 0.6)
    }
}
