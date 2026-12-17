import MerryCore
import SwiftUI

/// Stuck in the chimney: the menu bar is the chimney. Santa's legs kick down from the top edge, harder and harder, a
/// present falls out of his pocket, and then he pops out of sight and leaves one boot behind.
enum ChimneyShow: SurpriseShow {
    static let stills = [(name: "stuck-in-chimney", time: 6.4), (name: "stuck-in-chimney-2", time: 9.15)]

    static func emblem(_ box: GraphicsContext) {
        var santa = box
        santa.translateBy(x: 32, y: -17)
        santa.scaleBy(x: 0.3, y: 0.3)
        santa.paint(
            .blob([(-62, -30), (-82, 10), (-76, 52), (-40, 72), (0, 76), (40, 72), (76, 52), (82, 10), (62, -30)]),
            Paint.cranberry, outline: 3.5)
        belt(in: santa)
        legs(Pose(left: -0.14, right: 0.14, hasBoot: true), boots: Color(hex: 0x5A5A6A), in: santa)
        // The menu bar is the chimney.
        box.paint(.box(2, -1, 60, 6, round: 2.5), Paint.shade, outline: 1.2)
    }

    private static let falls = 0.2
    private static let sticks = 0.75
    private static let pocketPeeks = 4.9
    private static let presentDrops = 5.5
    private static let windsUp = 8.3
    private static let pops = 8.9
    private static let gone = 9.25
    private static let burstLife = 1.4

    private static let leather = Color(hex: 0x2A2A33)
    private static let gravity = 1800.0
    private static let presentSize: CGFloat = 64
    private static let thigh: CGFloat = 56
    private static let shin: CGFloat = 56
    private static let salt = 4300

    /// Where Santa sticks, as a share of the width. The garland charms around it swing, but he is not buried in them.
    private static func spot(_ set: StageSet) -> CGFloat { set.size.width * 0.62 }

    /// How hard Santa tries: a little at first, then more until the pop.
    private static func effort(_ set: StageSet) -> Double {
        guard set.time > sticks else { return 0 }
        return 0.12 + 0.88 * pow(set.progress(1.2, pops), 1.4)
    }

    /// How sooty Santa is, from 0 to 1.
    private static func soot(_ set: StageSet) -> Double { set.progress(1, pops) }

    /// The kicks speed up. This is the angle of the swing in radians.
    private static func rhythm(_ set: StageSet) -> Double { 4.5 * set.time + 0.4 * set.time * set.time }

    // MARK: Garland

    static func effects(_ set: StageSet) -> GarlandEffects {
        let center = CGPoint(x: set.x(spot(set)), y: StageSet.garlandHeight)
        let sign: Double = set.isMirrored ? -1 : 1
        var pushes: [GarlandEffects.Push] = []
        if set.time > sticks, set.time < pops {
            pushes.append(.init(center: center, reach: 380, strength: 70 * effort(set) * sign * sin(rhythm(set) + 1.3)))
        }
        if set.time > falls + 0.4, set.time < sticks + 0.15 {
            pushes.append(.init(center: center, reach: 420, strength: 60 * sign))
        }
        if set.time > pops - 0.05, set.time < pops + 0.35 {
            pushes.append(.init(center: center, reach: 560, strength: 110 * sign))
        }
        return GarlandEffects(pushes: pushes)
    }

    // MARK: Show

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        var stage = set.mirrored(context)
        stage.opacity *= 1 - set.ease(set.duration - 0.8, set.duration)
        let x = spot(set)
        smudge(x: x, strength: 0.25 + 0.4 * soot(set), set, stage)
        puffs(x: x, set, stage)
        drawSanta(x: x, set, stage)
        if set.time > pops { burst(x: x, set, stage) }
        if set.time > pocketPeeks { present(x: x, set, stage) }
        if set.time >= pops { boot(x: x, set, stage) }
    }

    /// Where Santa is vertically: he drops in, sticks with a jolt, sags before the pop and then shoots up and out.
    private static func lift(_ set: StageSet) -> CGFloat {
        let drop = set.progress(falls, sticks)
        var offset = -300 * (1 - drop * drop)
        if set.time > sticks {
            let age = set.time - sticks
            offset += 9 * exp(-9 * age) * sin(26 * age)
        }
        offset += 26 * set.ease(windsUp, pops - 0.05) * (1 - set.ease(pops - 0.05, pops + 0.08))
        return offset - 380 * set.ease(pops, gone)
    }

    private struct Pose {
        /// How far each leg swings from the hip, in radians. Positive swings to the right.
        var left: Double
        var right: Double
        var hasBoot: Bool
    }

    private static func pose(_ set: StageSet, hasBoot: Bool = true) -> Pose {
        let strength = effort(set) * 0.5
        let phase = rhythm(set)
        let idle = sin(set.time * 1.6) * 0.04
        let split = set.ease(pops, pops + 0.12) * 0.95
        // The legs kick nearly together, a little out of step, so they never cross and both boots show.
        let left = idle + strength * sin(phase)
        let right = idle * 0.6 + strength * sin(phase + 0.5)
        return Pose(left: left - split, right: right + split, hasBoot: hasBoot)
    }

    private static func drawSanta(x: CGFloat, _ set: StageSet, _ context: GraphicsContext) {
        guard set.time > falls, set.time < gone else { return }
        var santa = context
        santa.translateBy(x: x, y: lift(set))
        let squeeze = 1 + 0.025 * effort(set) * sin(rhythm(set) * 2)
        var coat = santa
        coat.scaleBy(x: squeeze, y: 1)
        coat.paint(
            .blob([(-62, -30), (-82, 10), (-76, 52), (-40, 72), (0, 76), (40, 72), (76, 52), (82, 10), (62, -30)]),
            Paint.cranberry, outline: 3)
        // The pocket, from which the present comes.
        coat.paint(.box(34, 14, 40, 36, round: 6), Paint.wine, outline: 2)
        coat.paint(.box(32, 12, 44, 12, round: 5), Paint.cranberry.darker(0.1), outline: 2)
        coat.ink(.line([(41, 33), (67, 33)]), 1, Paint.cranberry.lighter(0.3))
        // A button and a smudge of soot.
        coat.ball(-40, 26, 5, Paint.gold, outline: 1.5)
        belt(in: coat)
        let soot = soot(set)
        coat.fill(.oval(-42, 38, 40, 18), with: .color(Paint.ink.opacity(0.1 + 0.25 * soot)))
        legs(pose(set, hasBoot: set.time < pops), soot: 0.1 + 0.3 * soot, in: santa)
    }

    private static func belt(in context: GraphicsContext) {
        context.tube(.curve([(-78, 54), (-40, 64), (0, 67), (40, 64), (78, 54)]), 16, Color(hex: 0x30303A), edge: 20)
        context.paint(.box(-15, 51, 30, 28, round: 4), Paint.gold, outline: 2)
        context.paint(.box(-8, 58, 16, 14, round: 2), Color(hex: 0x30303A), outline: 1.5)
        context.paint(
            .blob([(-70, 72), (-62, 86), (0, 92), (62, 86), (70, 72), (0, 80)]), Paint.snow, outline: 2.5)
    }

    // MARK: Legs

    private static func legs(
        _ pose: Pose, soot: Double = 0.1, boots: Color = leather, in context: GraphicsContext
    ) {
        for (side, swing, hasBoot) in [(-1.0, pose.left, pose.hasBoot), (1.0, pose.right, true)] {
            leg(side: side, swing: swing, hasBoot: hasBoot, soot: soot, boots: boots, in: context)
        }
    }

    /// The hip, knee and foot of a leg. The shin trails the thigh, so a kick bends the knee.
    private static func joints(side: Double, swing: Double) -> (
        hip: CGPoint, knee: CGPoint, ankle: CGPoint, bend: Double
    ) {
        let hip = CGPoint(x: side * 28, y: 84)
        let bend = swing * 1.6 + 0.12
        let knee = CGPoint(x: hip.x + sin(swing) * thigh, y: hip.y + cos(swing) * thigh)
        let ankle = CGPoint(x: knee.x + sin(bend) * shin, y: knee.y + cos(bend) * shin)
        return (hip, knee, ankle, bend)
    }

    private static func leg(
        side: Double, swing: Double, hasBoot: Bool, soot: Double, boots: Color, in context: GraphicsContext
    ) {
        let joint = joints(side: side, swing: swing)
        let path = Path.line([(joint.hip.x, joint.hip.y), (joint.knee.x, joint.knee.y), (joint.ankle.x, joint.ankle.y)])
        context.tube(path, 44, Paint.cranberry, edge: 49)
        context.ink(path, 28, Paint.ink.opacity(soot))
        var foot = context
        foot.translateBy(x: joint.ankle.x, y: joint.ankle.y)
        foot.rotate(by: .radians(-joint.bend))
        if hasBoot {
            bootShape(side: side, color: boots, in: foot)
        } else {
            // Without the boot there is a sock.
            foot.tube(.line([(0, -10), (side * 6, 34)]), 28, Paint.snow, edge: 32)
            foot.ink(.line([(-12, 20), (12, 20)]), 5, Paint.cranberry)
        }
        cuff(in: foot)
    }

    /// The white fur at the top of a boot or sock, with the ankle at the origin.
    private static func cuff(in context: GraphicsContext) {
        context.paint(
            .blob([
                (-27, -22), (-14, -27), (0, -23), (14, -27), (27, -22), (28, -4), (14, 1), (0, -3), (-14, 1), (-28, -4),
            ]), Paint.snow, outline: 2)
    }

    /// A boot with the ankle at the origin and the toe to one side.
    private static func bootShape(side: Double, color: Color = leather, in context: GraphicsContext) {
        let toe = CGFloat(side)
        context.paint(
            .blob([
                (-21, -6), (21, -6), (22, 16), (toe * 36, 32), (toe * 34, 46), (toe * 8, 50), (-toe * 20, 48),
                (-toe * 23, 20),
            ]), color, outline: 2.5)
        context.ink(.line([(toe * -18, 43), (toe * 30, 43)]), 4.5, Paint.crust)
        context.ink(.curve([(-12, 2), (-13, 18)]), 3, .white.opacity(0.28))
    }

    // MARK: Things that fly

    /// A smear of soot around the hole on the top edge. It grows while Santa wriggles.
    private static func smudge(x: CGFloat, strength: Double, _ set: StageSet, _ context: GraphicsContext) {
        guard set.time > falls else { return }
        let size = CGSize(width: 440, height: 120)
        let center = CGPoint(x: x, y: 0)
        context.fill(
            .oval(center.x, center.y, size.width, size.height),
            with: .radialGradient(
                Gradient(colors: [Paint.ink.opacity(strength), Paint.ink.opacity(0)]), center: center, startRadius: 0,
                endRadius: size.width / 2))
    }

    /// Puffs of soot drift out beside him, and sink slowly.
    private static func puffs(x: CGFloat, _ set: StageSet, _ context: GraphicsContext) {
        let rate = 5.0
        let life = 2.2
        for (puff, born, age) in set.emissions(rate: rate, life: life) {
            guard born > sticks - 0.1, born < pops else { continue }
            let side: CGFloat = puff.isMultiple(of: 2) ? -1 : 1
            let px = x + side * (62 + scatter(puff, salt) * 50 + age * 40)
            let py = 6 + age * 44 + scatter(puff, salt + 1) * 14
            let radius = 13 + age * 20 + effort(set) * 7
            let fade = 1 - age / life
            sootBall(px, py, radius, 0.7 * fade, context)
        }
    }

    /// A soft dark ball that is thickest in the middle.
    private static func sootBall(
        _ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ opacity: Double, _ context: GraphicsContext
    ) {
        let dark = Color(hex: 0x2B2730)
        context.fill(
            .circle(x, y, radius),
            with: .radialGradient(
                Gradient(colors: [dark.opacity(opacity), dark.opacity(opacity * 0.7), dark.opacity(0)]),
                center: CGPoint(x: x, y: y), startRadius: 0, endRadius: radius))
    }

    /// The pop: a cloud of soot and a few stars.
    private static func burst(x: CGFloat, _ set: StageSet, _ context: GraphicsContext) {
        let age = set.time - pops
        guard age < burstLife else { return }
        for index in 0..<36 {
            let angle = (0.05 + 0.9 * scatter(index, salt + 2)) * .pi
            let speed = 150 + 600 * pow(scatter(index, salt + 3), 1.5)
            let distance = speed * (1 - exp(-age * 3)) / 3
            let px = x + cos(angle) * distance
            let py = 20 + sin(angle) * distance + 90 * age * age
            let radius = (12 + 22 * scatter(index, salt + 4)) * (0.6 + age * 0.8)
            sootBall(px, py, radius, 0.85 * max(0, 1 - age / burstLife), context)
        }
        guard age < 1.2 else { return }
        for index in 0..<9 {
            let angle = scatter(index, salt + 5) * 2 * .pi
            let distance = (90 + 260 * scatter(index, salt + 6)) * (1 - exp(-age * 4))
            let px = x + cos(angle) * distance
            let py = 40 + sin(angle) * distance * 0.8 + 90 * age * age
            context.fill(
                .star(px, py, outer: 12 + 6 * scatter(index, salt + 7), inner: 4.5),
                with: .color((index.isMultiple(of: 2) ? Paint.gold : Color.white).opacity(1 - age / 1.2)))
        }
    }

    /// The present peeks out of the pocket, falls to the bottom and bounces once.
    private static func present(x: CGFloat, _ set: StageSet, _ context: GraphicsContext) {
        let pocket = CGPoint(x: x + 54, y: 34)
        let rest = set.ground - presentSize * 0.42
        let landing = (2 * (rest - pocket.y) / gravity).squareRoot()
        let age = set.time - presentDrops
        var center = pocket
        var angle = 0.0
        var size = presentSize * (0.45 + 0.55 * set.ease(pocketPeeks, pocketPeeks + 0.5))
        if age > 0 {
            size = presentSize
            let fallen = min(age, landing)
            center = CGPoint(x: pocket.x + 14 * fallen, y: pocket.y + 0.5 * gravity * fallen * fallen)
            angle = 0.4 * fallen
            let bounce = age - landing
            let hop = 0.3 * gravity * landing
            if bounce > 0, bounce < 2 * hop / gravity {
                center.y -= hop * bounce - 0.5 * gravity * bounce * bounce
            }
            if bounce > 0 { angle = 0.4 * landing + 0.1 * min(1, bounce * 4) }
        } else {
            center.y -= 4 * sin(set.time * 14) * set.progress(pocketPeeks + 0.5, presentDrops)
        }
        context.picture(at: center, size: size, angle: angle) {
            CharmArt.draw(.present, variant: 2, isLit: false, in: $0)
        }
    }

    /// The left boot comes off in the kick, flies up a little and lands on its side on the bottom of the screen.
    private static func boot(x: CGFloat, _ set: StageSet, _ context: GraphicsContext) {
        let then = set.at(pops)
        let joint = joints(side: -1, swing: pose(then).left)
        // It starts on the ankle at the angle of the attached boot, and the centre sits 22 points below the ankle.
        let tilt = -joint.bend
        let start = CGPoint(
            x: x + joint.ankle.x - 22 * sin(tilt), y: lift(then) + joint.ankle.y + 22 * cos(tilt))
        let rest = set.ground - 26
        let launch = -380.0
        let landing = (-launch + sqrt(launch * launch + 2 * gravity * (rest - start.y))) / gravity
        let age = set.time - pops
        let fallen = min(age, landing)
        var center = CGPoint(x: start.x - 110 * fallen, y: start.y + launch * fallen + 0.5 * gravity * fallen * fallen)
        let hop = 0.25 * (launch + gravity * landing)
        let bounce = age - landing
        if bounce > 0, bounce < 2 * hop / gravity { center.y -= hop * bounce - 0.5 * gravity * bounce * bounce }
        // It turns once while it falls and ends up lying down.
        let spin = tilt + (-1.45 - 2 * .pi - tilt) * set.ease(pops, pops + landing)
        var drawing = context
        drawing.translateBy(x: center.x, y: center.y)
        drawing.rotate(by: .radians(spin + (bounce > 0 ? 0.1 * min(1, bounce * 4) : 0)))
        drawing.translateBy(x: 0, y: -22)
        bootShape(side: -1, in: drawing)
        cuff(in: drawing)
        guard bounce > 0, bounce < 0.8 else { return }
        for index in 0..<6 {
            let side: CGFloat = index.isMultiple(of: 2) ? -1 : 1
            let spread = bounce * (60 + CGFloat(index) * 14)
            context.fill(
                .circle(center.x + side * spread, rest + 14 - bounce * 16, 8 + bounce * 12),
                with: .color(.white.opacity(0.7 * (1 - bounce / 0.8))))
        }
    }
}
