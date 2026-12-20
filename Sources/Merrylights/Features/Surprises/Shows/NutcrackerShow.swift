import MerryCore
import SwiftUI

/// A wooden soldier marches in, kicks a walnut into his own jaw, cracks it, and a bit of shell flies into the garland.
enum NutcrackerShow: SurpriseShow {
    static let stills = [(name: "nutcracker", time: 5.9), (name: "nutcracker-2", time: 6.55)]

    static func emblem(_ box: GraphicsContext) {
        // Only the hat, the face and the coat fit, and they read better than a whole soldier.
        var soldier = box
        soldier.clip(to: Path(CGRect(x: 0, y: 0, width: 64, height: 64)))
        soldier.translateBy(x: 32, y: 91)
        soldier.scaleBy(x: 0.75, y: 0.75)
        figure(Pose(), in: soldier)
    }

    private static let stops = 2.8
    private static let rolls = 2.9
    private static let rests = 4.2
    private static let kicks = 4.75
    private static let catches = 5.55
    private static let cracks = 5.7
    private static let hits = 6.55
    private static let salutes = 7.4
    private static let lowersHand = 9.0
    private static let leaves = 9.5
    private static let scale: CGFloat = 2.3
    private static let legLength: CGFloat = 27
    private static let stepLength: CGFloat = 46
    private static let walnutSpot: CGFloat = 31
    private static let walnutRadius: CGFloat = 6
    private static let mouth = CGPoint(x: 0, y: -63)
    private static let jawOpening: CGFloat = 12
    private static let gravity: CGFloat = 1500
    private static let bitCount = 16

    /// What the soldier does at one moment.
    private struct Pose {
        var phase = 0.0
        /// 1 while he marches, 0 when he stands at attention.
        var swing = 0.0
        /// How far the right leg swings out.
        var kick = 0.0
        var jaw: CGFloat = 0
        var salute = 0.0
        /// Which way the pupils look, from -1 to 1.
        var gaze: CGFloat = 0
    }

    /// The branch of the garland that the shell hits, in screen points.
    private static func target(_ set: StageSet) -> CGPoint {
        let aim = set.x(soldierSpot(set) + 100)
        let hung = set.garland?.charms.filter(\.dangles) ?? []
        guard let layout = set.garland,
            let charm = hung.min(by: { abs($0.anchor.x - aim) < abs($1.anchor.x - aim) })
        else { return CGPoint(x: aim, y: 70) }
        return charm.center(size: layout.charmSize)
    }

    static func effects(_ set: StageSet) -> GarlandEffects {
        guard set.time > hits - 0.1, set.time < hits + 0.35 else { return GarlandEffects() }
        let strength: Double = set.isMirrored ? 70 : -70
        return GarlandEffects(pushes: [.init(center: target(set), reach: 380, strength: strength)])
    }

    private static func soldierSpot(_ set: StageSet) -> CGFloat { set.size.width * 0.42 }

    private static func soldierX(_ set: StageSet) -> CGFloat {
        let spot = soldierSpot(set)
        switch set.time {
        case ..<stops: return -140 + (spot + 140) * set.progress(0, stops)
        case ..<leaves: return spot
        default: return spot + (set.size.width + 160 - spot) * set.progress(leaves, set.duration - 0.2)
        }
    }

    /// The right leg winds up, then swings out and back.
    private static func kickAngle(_ set: StageSet) -> Double {
        let windUp = -0.35 * set.ease(kicks - 0.6, kicks - 0.25)
        let swing = 1.75 * set.ease(kicks - 0.25, kicks + 0.1)
        return (windUp + swing) * (1 - set.ease(kicks + 0.45, kicks + 0.9))
    }

    private static func jaw(_ set: StageSet, marching: Double, phase: Double) -> CGFloat {
        let opens = set.ease(kicks, kicks + 0.3)
        let closes = set.progress(cracks, cracks + 0.1)
        var jaw = jawOpening * CGFloat(opens * (1 - closes))
        let chewing = set.time - cracks - 0.5
        if chewing > 0, chewing < 1.1 { jaw += 4 * CGFloat(abs(sin(chewing * 9))) }
        // The jaw clacks with every step, like the toy it is.
        return jaw + 2.5 * CGFloat(marching * max(0, sin(phase)))
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let stage = set.mirrored(context)
        let x = soldierX(set)
        let goal = target(set)
        let aim = CGPoint(x: set.x(goal.x), y: goal.y)
        let age = set.time - cracks
        let jolt = age > 0 && age < 0.4 ? CGFloat(sin(age * 60) * 3 * exp(-age * 14)) : 0
        let marching = set.time < stops ? 1.0 : set.ease(leaves, leaves + 0.2)
        let phase = Double(x * .pi / stepLength)
        var pose = Pose(phase: phase, swing: marching, kick: kickAngle(set))
        pose.jaw = jaw(set, marching: marching, phase: phase)
        pose.salute = set.ease(salutes, salutes + 0.3) - set.ease(lowersHand, lowersHand + 0.3)
        pose.gaze = set.time > rolls && set.time < catches ? 1 : 0

        var soldier = stage
        soldier.translateBy(x: x + jolt, y: set.ground)
        soldier.scaleBy(x: scale, y: scale)
        figure(pose, in: soldier)

        let heart = CGPoint(x: x + mouth.x * scale, y: set.ground + mouth.y * scale)
        walnut(set, x: x, heart: heart, stage)
        if age > 0 {
            burst(age: age, at: heart, stage)
            shell(age: age, from: heart, to: aim, set, stage)
        }
    }

    // MARK: The walnut and the shell

    private static func walnut(_ set: StageSet, x: CGFloat, heart: CGPoint, _ context: GraphicsContext) {
        guard set.time > rolls, set.time < cracks else { return }
        let radius = walnutRadius * scale
        let rest = x + walnutSpot * scale
        var position = CGPoint(x: rest, y: set.ground - radius)
        var angle = 0.0
        if set.time < kicks {
            let start = set.size.width + 40
            let slide = 1 - pow(1 - set.progress(rolls, rests), 2)
            position.x = start + (rest - start) * slide
            angle = Double((position.x - start) / radius)
        } else if set.time < catches {
            let flight = set.progress(kicks, catches)
            let rise = 4 * 84 * flight * (1 - flight)
            position = CGPoint(
                x: x + walnutSpot * scale * (1 - flight),
                y: set.ground + (-walnutRadius - 60 * flight - rise) * scale)
            angle = flight * 10
        } else {
            position = heart
        }
        var nut = context
        nut.translateBy(x: position.x, y: position.y)
        nut.rotate(by: .radians(angle))
        nut.scaleBy(x: scale, y: scale)
        nut.ball(0, 0, walnutRadius, Paint.cookie)
        nut.ink(.curve([(0, -6), (-1.5, 0), (0, 6)]), 0.9, Paint.crust)
        nut.ink(.curve([(-4, -3), (-3, 0.5), (-4, 3.5)]), 0.7, Paint.crust)
        nut.ink(.curve([(4, -3), (3, 0.5), (4, 3.5)]), 0.7, Paint.crust)
    }

    /// The pop of the crack, which fades in a blink and does not flash.
    private static func burst(age: Double, at heart: CGPoint, _ context: GraphicsContext) {
        guard age < 0.35 else { return }
        let fade = 1 - age / 0.35
        let outer = 36 + age * 260
        context.fill(
            .star(heart.x, heart.y, outer: outer, inner: outer * 0.5, points: 8),
            with: .color(Paint.gold.opacity(0.85 * fade)))
        context.fill(
            .star(heart.x, heart.y, outer: outer * 0.6, inner: outer * 0.3, points: 8),
            with: .color(.white.opacity(0.9 * fade)))
    }

    private static func shell(
        age: Double, from heart: CGPoint, to aim: CGPoint, _ set: StageSet, _ context: GraphicsContext
    ) {
        let colors = [Paint.cookie, Paint.crust, Paint.fur]
        let piece = Path.polygon([(-6, -2), (-1, -6), (6, -3), (5, 3), (-2, 5)])
        if age < 1.6 {
            for index in 0..<bitCount {
                let angle = -Double.pi / 2 + (scatter(index, 4010) - 0.5) * 2.4
                let speed = 380 + scatter(index, 4011) * 560
                var bit = context
                bit.opacity = min(1, (1.6 - age) / 0.5)
                bit.translateBy(
                    x: heart.x + CGFloat(cos(angle) * speed * age),
                    y: heart.y + CGFloat(sin(angle) * speed * age) + gravity * CGFloat(age * age) / 2)
                bit.rotate(by: .radians(scatter(index, 4012) * 6 + age * 9 * (scatter(index, 4013) - 0.5)))
                let size = 0.6 + scatter(index, 4014) * 0.6
                bit.scaleBy(x: size, y: size)
                bit.paint(piece, colors[index % colors.count], outline: 1.2)
            }
        }
        flyingPiece(from: heart, to: aim, set, context)
    }

    /// The one piece that is aimed at the garland. It arrives a moment after the rest.
    private static func flyingPiece(
        from heart: CGPoint, to aim: CGPoint, _ set: StageSet, _ context: GraphicsContext
    ) {
        let flight = set.progress(cracks, hits)
        let fall = max(0, set.time - hits)
        guard fall < 1 else { return }
        var piece = context
        piece.opacity = 1 - fall
        piece.translateBy(
            x: heart.x + (aim.x - heart.x) * CGFloat(flight) + CGFloat(fall * 70),
            y: heart.y + (aim.y - heart.y) * CGFloat(1 - pow(1 - flight, 2)) + gravity * CGFloat(fall * fall) / 2)
        piece.rotate(by: .radians((flight + fall) * 9))
        piece.scaleBy(x: 1.5, y: 1.5)
        piece.paint(.blob([(-10, 0), (-7, -8), (0, -11), (7, -8), (10, 0), (0, 3)]), Paint.cookie, outline: 1.2)
        piece.ink(.curve([(-5, -2), (0, -6), (5, -2)]), 0.9, Paint.crust)
        guard fall > 0, fall < 0.5 else { return }
        for index in 0..<6 {
            let angle = Double(index) * .pi / 3 + 0.3
            let distance = 12 + fall * 120
            context.fill(
                .star(
                    aim.x + CGFloat(cos(angle) * distance), aim.y + CGFloat(sin(angle) * distance), outer: 8,
                    inner: 3, points: 4),
                with: .color(Paint.gold.opacity(1 - fall / 0.5)))
        }
    }

    // MARK: The soldier

    private static let coat = Color(hex: 0xC8202F)
    private static let hatBlack = Color(hex: 0x24232C)

    /// Draws the soldier facing the front, with his feet at the origin and the hat on top.
    private static func figure(_ pose: Pose, in context: GraphicsContext) {
        let lifts = (
            left: CGFloat(pose.swing * 5 * max(0, sin(pose.phase))),
            right: CGFloat(pose.swing * 5 * max(0, -sin(pose.phase)))
        )
        legs(pose, lifts: lifts, in: context)
        var upper = context
        upper.translateBy(x: 0, y: -0.45 * max(lifts.left, lifts.right))
        body(in: upper)
        arms(pose, lifts: lifts, in: upper)
        head(pose, in: upper)
        saluteArm(pose, lift: lifts.right, in: upper)
    }

    private static func legs(_ pose: Pose, lifts: (left: CGFloat, right: CGFloat), in context: GraphicsContext) {
        func leg(_ side: CGFloat, lift: CGFloat, angle: Double) {
            let hip = CGPoint(x: side * 6, y: -legLength)
            let foot = CGPoint(
                x: hip.x + CGFloat(sin(angle)) * legLength + side * lift * 0.2,
                y: hip.y + CGFloat(cos(angle)) * legLength - lift)
            context.tube(.line([(hip.x, hip.y), (foot.x, foot.y)]), 9, Paint.snow, edge: 12)
            context.paint(.oval(foot.x + side, foot.y - 2, 15, 9), Color(hex: 0x2B2B35), outline: 1.2)
        }
        leg(-1, lift: lifts.left, angle: 0)
        leg(1, lift: lifts.right, angle: pose.kick)
    }

    private static func body(in context: GraphicsContext) {
        context.paint(.box(-15, -62, 30, 38, round: 6), coat)
        context.paint(.polygon([(-13, -60), (-8, -60), (14, -38), (9, -38)]), Paint.snow, outline: 1)
        context.paint(.box(-15.5, -39, 31, 5, round: 1), Paint.gold, outline: 1.2)
        context.paint(.box(-3.5, -40, 7, 7, round: 1), Paint.amber, outline: 1.2)
        for y in [-55.0, -48] { context.ball(-6, y, 1.9, Paint.gold, outline: 0.8) }
        context.paint(.box(-9, -63, 18, 5, round: 2), Paint.gold, outline: 1.2)
        for side in [-1.0, 1] { context.paint(.oval(side * 16, -60, 10, 6), Paint.gold, outline: 1.2) }
    }

    private static func arms(_ pose: Pose, lifts: (left: CGFloat, right: CGFloat), in context: GraphicsContext) {
        func arm(_ side: CGFloat, lift: CGFloat) {
            let shoulder = CGPoint(x: side * 15, y: -58)
            context.tube(
                .line([
                    (shoulder.x, shoulder.y), (side * 20, -44 - lift * 0.5), (side * 21, -32 - lift),
                ]), 8, coat, edge: 11)
            context.ball(side * 21, -30 - lift, 4.6, Paint.snow, outline: 1.2)
        }
        arm(1, lift: lifts.left)
        if pose.salute <= 0 { leftArm(pose, lift: lifts.right, in: context) }
    }

    /// The left arm swings from its place at the side up to the brim of the hat. The salute draws it over the head.
    private static func saluteArm(_ pose: Pose, lift: CGFloat, in context: GraphicsContext) {
        guard pose.salute > 0 else { return }
        leftArm(pose, lift: lift, in: context)
    }

    private static func leftArm(_ pose: Pose, lift: CGFloat, in context: GraphicsContext) {
        let up = CGFloat(pose.salute)
        let rest = 1 - up
        let elbow = CGPoint(x: -20 - 11 * up, y: -44 - lift * 0.5 * rest - 24 * up)
        let hand = CGPoint(x: -21 + 10 * up, y: -32 - lift * rest - 61 * up)
        context.tube(.line([(-15, -58), (elbow.x, elbow.y), (hand.x, hand.y)]), 8, coat, edge: 11)
        context.ball(hand.x, hand.y + 2 * rest, 4.6, Paint.snow, outline: 1.2)
    }

    private static func head(_ pose: Pose, in context: GraphicsContext) {
        let jaw = pose.jaw
        // The lever at the back lifts when the mouth opens, and snaps down to crack.
        context.tube(.line([(10, -66), (24, -70), (31, -78 - jaw * 1.2)]), 4, Paint.crust, edge: 6.5)
        context.ball(31, -78 - jaw * 1.2, 3, Paint.cocoa, outline: 1)

        context.paint(.box(-13, -88, 26, 21, round: 5), Paint.skin)
        for side in [-1.0, 1] {
            context.fill(.circle(side * 8.5, -73.5, 3.4), with: .color(Paint.blush.opacity(0.55)))
            context.paint(.oval(side * 6.5, -80, 8.5, 8.5), .white, outline: 1)
            context.fill(.circle(side * 6.5 + pose.gaze * 1.6, -80, 2.5), with: .color(Paint.ink))
            context.fill(.circle(side * 6.5 + pose.gaze * 1.6 - 0.8, -81, 0.8), with: .color(.white))
            context.paint(.oval(side * 7, -86.5, 9, 3), Paint.snow, outline: 0.9)
        }
        context.ball(0, -76, 3.4, Paint.blush, outline: 1)

        if jaw > 0.6 {
            context.fill(.box(-10, -67, 20, jaw + 0.5, round: 1), with: .color(Paint.ink))
            context.fill(.box(-8, -67, 16, min(jaw, 2.6)), with: .color(.white))
        }
        context.paint(.box(-13, -67 + jaw, 26, 11, round: 4), Paint.skin)
        if jaw > 4 { context.fill(.box(-8, -67 + jaw, 16, 2.6), with: .color(.white)) }
        context.paint(
            .blob([
                (-13, -61 + jaw), (0, -59 + jaw), (13, -61 + jaw), (10, -50 + jaw), (0, -42 + jaw), (-10, -50 + jaw),
            ]),
            Paint.snow, outline: 1.2)
        context.paint(
            .blob([(-12, -69), (-5, -72), (0, -69.5), (5, -72), (12, -69), (6, -65.5), (0, -67.5), (-6, -65.5)]),
            Paint.snow, outline: 1.1)

        context.paint(.box(-12, -118, 24, 30, round: 3), hatBlack)
        context.paint(.box(-15, -90, 30, 5, round: 2), hatBlack)
        context.paint(.box(-12, -98, 24, 5, round: 1), Paint.gold, outline: 1)
        context.paint(.star(0, -108, outer: 6.5, inner: 2.8), Paint.gold, outline: 0.9)
        context.gloss(.box(-9, -115, 3, 20, round: 1.5), 0.2)
    }
}
