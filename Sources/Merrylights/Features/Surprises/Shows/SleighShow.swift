import MerryCore
import SwiftUI

/// Santa, four reindeer and some loose cargo.
enum SleighShow: SurpriseShow {
    static let stills = [(name: "sleigh", time: 8.2)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.santa, variant: 0, isLit: true, in: box) }

    private static let scale: CGFloat = 1.5
    private static let drops = [4.0, 5.2, 6.4, 7.5, 8.5]

    private static func position(_ set: StageSet, at time: Double) -> CGPoint {
        let along = (time / (set.duration - 2)) * (set.size.width + 1000) - 560
        let height = set.size.height * 0.3 + sin(time * 0.75) * set.size.height * 0.09
        return CGPoint(x: along, y: height)
    }

    /// The garland shakes as the sleigh passes under it.
    static func effects(_ set: StageSet) -> GarlandEffects {
        let sleigh = position(set, at: set.time)
        let push = GarlandEffects.Push(
            center: CGPoint(x: set.x(sleigh.x), y: 20), reach: 260, strength: set.isMirrored ? 16 : -16)
        return GarlandEffects(pushes: [push])
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        for (index, drop) in drops.enumerated() where set.time > drop { parcel(index, dropped: drop, set, context) }
        let sleigh = position(set, at: set.time)
        let next = position(set, at: set.time + 0.1)
        let tilt = atan2(next.y - sleigh.y, next.x - sleigh.x)
        dust(set, context)
        var team = context
        team.translateBy(x: set.x(sleigh.x), y: sleigh.y)
        if set.isMirrored { team.scaleBy(x: -1, y: 1) }
        team.rotate(by: .radians(tilt))
        team.scaleBy(x: scale, y: scale)
        drawTeam(time: set.time, in: team)
    }

    /// The running and waving start over after this many seconds, so a short loop of images can show the team.
    static let loop = Double.pi / 2

    /// Draws sleigh and reindeer flying to the right. The origin is the sleigh's seat.
    static func drawTeam(time: Double, in context: GraphicsContext) {
        let deer: [(CGFloat, CGFloat)] = [(92, -4), (148, 2), (204, -4), (262, 2)]
        for (index, place) in deer.enumerated() {
            let bob = sin(time * 4 + Double(index) * 1.3) * 3
            let from = index == 0 ? (30.0, -2.0) : (deer[index - 1].0 + 12, deer[index - 1].1)
            context.ink(
                .curve([(from.0, from.1), ((from.0 + place.0) / 2, 6), (place.0 - 4, place.1 + bob)]), 1.4, Paint.gold)
            runningDeer(
                at: CGPoint(x: place.0, y: place.1 + bob), phase: time * 8 + Double(index) * 0.9,
                hasRedNose: index == 3,
                in: context)
        }
        drawSleigh(time: time, in: context)
    }

    private static func drawSleigh(time: Double, in context: GraphicsContext) {
        // The sack and its presents sit behind Santa.
        context.paint(.blob([(-34, 4), (-42, -18), (-34, -36), (-18, -40), (-6, -24), (-6, 4)]), Color(hex: 0x9C6B3A))
        context.ink(.curve([(-38, -26), (-24, -30), (-12, -28)]), 2, Paint.gold)
        context.picture(at: CGPoint(x: -36, y: -38), size: 22, angle: -0.35) {
            CharmArt.draw(.present, variant: 1, isLit: false, in: $0)
        }
        context.picture(at: CGPoint(x: -20, y: -44), size: 20, angle: 0.2) {
            CharmArt.draw(.present, variant: 2, isLit: false, in: $0)
        }
        // Santa's body and a waving arm.
        context.paint(.blob([(-10, 4), (-9, -16), (2, -24), (14, -16), (17, 4)]), Paint.cranberry)
        context.picture(at: CGPoint(x: 4, y: -34), size: 34) {
            CharmArt.draw(.santa, variant: 0, isLit: time.truncatingRemainder(dividingBy: 3) < 0.4, in: $0)
        }
        let wave = sin(time * 8) * 5
        context.tube(.line([(12, -12), (25, -26 + wave)]), 5.4, Paint.cranberry, edge: 8)
        context.ball(26, -28 + wave, 4, Paint.snow, outline: 1.2)
        context.paint(
            .blob([
                (-44, -12), (-40, 10), (-22, 17), (14, 17), (32, 8), (36, -12), (42, -20), (34, -22), (27, -8), (4, -3),
                (-26, -5), (-38, -20), (-48, -21),
            ]),
            Paint.cranberry)
        context.ink(.curve([(-36, -8), (-30, 4), (-12, 9), (12, 8), (26, 0)]), 2, Paint.gold)
        let runner = Path.curve([(-44, 18), (-30, 26), (10, 26), (36, 24), (46, 14), (40, 8)])
        context.tube(runner, 2.8, Paint.gold, edge: 5)
        for x in [-24.0, 14] { context.ink(.line([(x, 15), (x, 25)]), 3) }
    }

    /// A reindeer at a gallop, seen from the side and facing right.
    static func runningDeer(at point: CGPoint, phase: Double, hasRedNose: Bool, in context: GraphicsContext) {
        var deer = context
        deer.translateBy(x: point.x, y: point.y)
        let stride = sin(phase)
        func leg(_ x: CGFloat, _ swing: Double, _ color: Color) {
            let knee = CGPoint(x: x + swing * 7, y: 15)
            let foot = CGPoint(x: knee.x + swing * 7 - 2, y: 25 - abs(swing) * 3)
            let path = Path.line([(x, 6), (knee.x, knee.y), (foot.x, foot.y)])
            deer.tube(path, 3.2, color, edge: 5.5)
        }
        leg(-11, -stride, Paint.fur.darker(0.25))
        leg(12, stride * 0.9, Paint.fur.darker(0.25))
        deer.ball(-20, -3, 3, Paint.snow, outline: 1)
        deer.paint(.blob([(-19, -2), (-14, -9), (2, -8), (14, -11), (19, -3), (13, 8), (-4, 9), (-16, 8)]), Paint.fur)
        leg(-14, stride, Paint.fur)
        leg(15, -stride * 0.9, Paint.fur)
        deer.paint(.blob([(10, -6), (16, -22), (25, -24), (24, -12), (18, 0)]), Paint.fur)
        deer.paint(.blob([(17, -26), (24, -31), (33, -25), (36, -20), (29, -17), (20, -18)]), Paint.fur)
        let antlers = Path { path in
            path.addPath(.curve([(22, -29), (19, -38), (23, -46)]))
            path.addPath(.line([(20, -37), (13, -42)]))
            path.addPath(.curve([(25, -30), (28, -38), (34, -42)]))
        }
        deer.tube(antlers, 1.9, Color(hex: 0xD9A066), edge: 3.6)
        deer.fill(.circle(26, -25, 1.6), with: .color(Paint.ink))
        deer.paint(.box(13, -13, 10, 4, round: 2), Paint.cranberry, outline: 1)
        deer.ball(15, -7, 2.2, Paint.gold, outline: 0.8)
        deer.ball(36, -21, hasRedNose ? 3.4 : 2, hasRedNose ? Color(hex: 0xFF3434) : Paint.ink, outline: 0.8)
        if hasRedNose { deer.glow(at: CGPoint(x: 36, y: -21), radius: 26, color: Color(hex: 0xFF4040), strength: 1) }
    }

    /// Gold dust that hangs in the air behind the runners.
    private static func dust(_ set: StageSet, _ context: GraphicsContext) {
        for index in 0..<110 {
            let age = (set.time * 1.1 + scatter(index, 5) * 2.4).truncatingRemainder(dividingBy: 2.4)
            let born = set.time - age
            guard born > 0 else { continue }
            let origin = position(set, at: born)
            let x = set.x(origin.x - 30 + scatter(index, 6) * 50)
            let y = origin.y + 40 + age * 34 + scatter(index, 7) * 30
            let life = 1 - age / 2.4
            let radius = 1 + scatter(index, 8) * 2.6 * life
            let color = index.isMultiple(of: 3) ? Color.white : Paint.gold
            context.fill(
                .star(x, y, outer: radius * 2, inner: radius * 0.7, points: 4), with: .color(color.opacity(life)))
        }
    }

    private static func parcel(_ index: Int, dropped: Double, _ set: StageSet, _ context: GraphicsContext) {
        let age = set.time - dropped
        let start = position(set, at: dropped)
        let landing = set.ground - 24
        let speed = 170.0
        let fallTime = (landing - start.y) / speed
        let hasLanded = age > fallTime
        let y = min(landing, start.y + age * speed)
        let sway = hasLanded ? 0 : sin(age * 2.4 + Double(index)) * 0.22
        let x = set.x(start.x - 40 + (hasLanded ? fallTime : age) * 24)
        let opacity = 1 - set.progress(set.duration - 1.2, set.duration)
        var drop = context
        drop.opacity *= opacity
        drop.translateBy(x: x, y: y)
        drop.rotate(by: .radians(sway))
        let open = hasLanded ? max(0, 1 - (age - fallTime) * 2.5) : min(1, age * 2.5)
        if open > 0 {
            var chute = drop
            chute.translateBy(x: 0, y: -14)
            chute.scaleBy(x: open, y: open)
            for x in [-30.0, -10, 10, 30] { chute.ink(.line([(0, 0), (x, -44)]), 1, .white) }
            let colors = [Paint.cranberry, Paint.snow, Paint.pine, Paint.snow, Paint.cranberry]
            for (stripe, color) in colors.enumerated() {
                let left = -34 + CGFloat(stripe) * 13.6
                chute.paint(
                    .blob([
                        (left, -43), (left * 0.75, -62), (0, -78), ((left + 13.6) * 0.75, -62), (left + 13.6, -43),
                        (left + 6.8, -47),
                    ]),
                    color, outline: 1)
            }
        }
        let squash = hasLanded ? exp(-(age - fallTime) * 6) * 0.3 : 0
        drop.scaleBy(x: 1 + squash, y: 1 - squash)
        drop.picture(at: .zero, size: 46) { CharmArt.draw(.present, variant: index, isLit: false, in: $0) }
    }
}
