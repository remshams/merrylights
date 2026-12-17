import MerryCore
import SwiftUI

/// Yeti: big footprints walk across, then a shy yeti peeks out, steps in and makes a snow angel.
enum YetiShow: SurpriseShow {
    static let stills = [(name: "yeti", time: 6.3), (name: "yeti-2", time: 9.6)]

    static func emblem(_ box: GraphicsContext) {
        var yeti = box
        yeti.clip(to: Path(CGRect(x: 0, y: 0, width: 64, height: 64)))
        yeti.translateBy(x: 32, y: 74)
        yeti.scaleBy(x: 0.4, y: 0.4)
        var pose = Pose()
        pose.mood = .happy
        figure(pose, in: yeti)
    }

    private enum Mood { case shy, happy, joy }

    /// Everything that changes about the yeti from one moment to the next.
    private struct Pose {
        var x: CGFloat = 0
        var y: CGFloat = 0
        var angle = 0.0
        /// How far the head leans sideways out of the body, to peek around the screen edge.
        var headLean: CGFloat = 0
        var headTilt = 0.0
        /// -1 to 1, where the pupils look.
        var look = 0.0
        /// Arm angles from hanging down. Pi is straight up.
        var leftArm = 0.1
        var rightArm = 0.1
        /// How far the legs spread.
        var spread = 0.05
        /// -1 to 1, the foot that is lifted while it walks.
        var step = 0.0
        var mood = Mood.happy
        var blush = 0.4
    }

    private static let printCount = 9
    private static let firstPrint = 0.4
    private static let printGap = 0.45
    private static let peeks = 4.8
    private static let looks = 5.9
    private static let steps = 6.8
    private static let falls = 7.8
    private static let lies = 8.5
    private static let sweeps = 8.7
    private static let rests = 11.3
    private static let standsUp = 12.0
    private static let waves = 12.1
    private static let leaves = 14.8
    private static let fadeStart = 13.4

    private static let scale: CGFloat = 1.15
    private static let armLength: CGFloat = 112
    private static let legLength: CGFloat = 70
    private static let shoulder = CGPoint(x: 64, y: -48)
    private static let hip = CGPoint(x: 34, y: 70)
    /// The angel's arms swing between these angles, and its legs between those.
    private static let armSwing = (middle: 1.4, reach: 1.3)
    private static let legSwing = (middle: 0.3, reach: 0.25)
    private static let strokes = 2.0

    private static let fur = Color(hex: 0xDCEEFF)
    private static let face = Color(hex: 0x39466A)
    private static let faceLight = Color(hex: 0x56658C)

    private static func along(_ time: Double, _ start: Double, _ end: Double) -> Double {
        min(1, max(0, (time - start) / (end - start)))
    }

    private static func smooth(_ value: Double) -> Double { value * value * (3 - 2 * value) }

    /// Where the yeti lies down. The footprints lead there, a little to the right of the middle.
    private static func bed(_ set: StageSet) -> CGPoint {
        CGPoint(x: set.size.width * 0.74, y: set.ground - 250)
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        var stage = context
        if set.isMirrored {
            stage.translateBy(x: set.size.width, y: 0)
            stage.scaleBy(x: -1, y: 1)
        }
        var ground = stage
        ground.opacity *= 1 - along(set.time, fadeStart, leaves)
        footprints(set, ground)
        if set.time > lies { snowAngel(set, ground) }
        guard let pose = pose(set) else { return }
        var yeti = stage
        yeti.translateBy(x: pose.x, y: pose.y)
        yeti.rotate(by: .radians(pose.angle))
        yeti.scaleBy(x: scale, y: scale)
        figure(pose, in: yeti)
        if set.time > sweeps, set.time < rests { trails(set, bed(set), stage) }
        if set.time > falls + 0.7, set.time < falls + 1.7 { thump(set, bed(set), stage) }
    }

    // MARK: Footprints

    /// A bare foot seen from above, toes to the right. The left foot is the right one turned over.
    private static func footprint(isLeft: Bool) -> Path {
        let flip: CGFloat = isLeft ? -1 : 1
        let sole = Path.blob([
            (-58, 2), (-54, -12), (-36, -16), (-14, -17), (10, -24), (30, -24), (38, -8), (38, 12), (30, 24), (10, 26),
            (-10, 14), (-34, 10), (-54, 16),
        ])
        return Path { path in
            path.addPath(sole.applying(CGAffineTransform(scaleX: 0.88, y: flip)))
            for (x, y, radius) in [(44.5, -19.0, 5.5), (50, -9, 6.2), (52, 0.5, 6.8), (50, 10.5, 7.4), (44, 22, 8.6)] {
                path.addPath(.circle(x, y * flip, radius))
            }
        }
    }

    /// An invisible giant walks across. Each foot dents the snow and puffs it up.
    private static func footprints(_ set: StageSet, _ context: GraphicsContext) {
        for index in 0..<printCount {
            let born = firstPrint + Double(index) * printGap
            let age = set.time - born
            guard age >= 0 else { continue }
            let spot = CGPoint(
                x: set.size.width * (0.06 + 0.88 * CGFloat(index) / CGFloat(printCount - 1)),
                y: set.ground - 78 + (index.isMultiple(of: 2) ? -14 : 14))
            var print = context
            print.translateBy(x: spot.x, y: spot.y)
            let pop = 0.7 + 0.3 * smooth(min(1, age / 0.15))
            print.scaleBy(x: pop * 1.35, y: pop * 1.35)
            let shape = footprint(isLeft: index.isMultiple(of: 2))
            // The rim of the dent is in shade and the floor of it catches the light.
            print.ink(shape, 4, Paint.frost)
            print.fill(shape, with: .color(Paint.frost))
            var floor = print
            floor.clip(to: shape)
            floor.fill(shape.offsetBy(dx: 3, dy: 4), with: .color(Paint.ice))
            if age < 0.8 { puff(at: CGPoint(x: spot.x - 20, y: spot.y + 8), age: age, salt: 480 + index * 7, context) }
        }
    }

    private static func puff(at point: CGPoint, age: Double, salt: Int, _ context: GraphicsContext) {
        for index in 0..<7 {
            let angle = -.pi * (0.1 + 0.8 * scatter(index, salt))
            let speed = 50 + scatter(index, salt + 1) * 80
            let center = CGPoint(x: point.x + cos(angle) * speed * age, y: point.y + sin(angle) * speed * age * 0.8)
            let radius = 8 + age * 22 + scatter(index, salt + 2) * 6
            context.fill(
                .circle(center.x, center.y, radius), with: .color(Paint.shade.opacity(0.85 * (1 - age / 0.8))))
            context.fill(
                .circle(center.x - radius * 0.2, center.y - radius * 0.25, radius * 0.75),
                with: .color(.white.opacity(0.95 * (1 - age / 0.8))))
        }
    }

    /// The yeti lands with a thump and the snow jumps.
    private static func thump(_ set: StageSet, _ spot: CGPoint, _ context: GraphicsContext) {
        let age = set.time - (falls + 0.7)
        for side in [-1.0, 1.0] {
            puff(at: CGPoint(x: spot.x + side * 170, y: spot.y + 150), age: age * 0.8, salt: 500 + Int(side), context)
        }
    }

    // MARK: Snow angel

    /// The angel swings its arms and legs to and fro and ends with them down.
    private static func swing(_ time: Double) -> (arm: Double, leg: Double) {
        let phase = along(time, sweeps, rests) * 2 * .pi * strokes
        let wave = 1 - cos(phase)
        let arm = armSwing.middle - armSwing.reach + wave * armSwing.reach
        let leg = legSwing.middle - legSwing.reach + wave * legSwing.reach
        return (arm, leg)
    }

    /// What the angel has swept so far, which is the stroke up to the first turn.
    private static func swept(_ time: Double) -> (arm: Double, leg: Double) {
        let turn = sweeps + (rests - sweeps) / (2 * strokes)
        return swing(min(time, turn))
    }

    private static func snowAngel(_ set: StageSet, _ context: GraphicsContext) {
        let spot = bed(set)
        var print = context
        print.translateBy(x: spot.x, y: spot.y)
        print.rotate(by: .radians(-.pi / 2))
        print.scaleBy(x: scale, y: scale)
        print.opacity *= smooth(along(set.time, lies, lies + 0.3))
        let reach = swept(set.time)
        var shape = Path()
        shape.addPath(Self.fluff(0, 8, 76, 90, tufts: 12, depth: 0.04))
        shape.addPath(.circle(0, -108, 50))
        for side in [-1.0, 1.0] {
            var arm = Path()
            let start = CGPoint(x: side * shoulder.x, y: shoulder.y)
            arm.move(to: start)
            for step in 0...10 {
                let angle = reach.arm * Double(step) / 10
                arm.addLine(
                    to: CGPoint(
                        x: start.x + side * (armLength + 22) * sin(angle), y: start.y + (armLength + 22) * cos(angle)))
            }
            arm.closeSubpath()
            shape.addPath(arm)
            var leg = Path()
            let top = CGPoint(x: side * hip.x, y: hip.y)
            leg.move(to: top)
            for step in 0...6 {
                let angle = reach.leg * Double(step) / 6
                leg.addLine(
                    to: CGPoint(
                        x: top.x + side * (legLength + 30) * sin(angle), y: top.y + (legLength + 30) * cos(angle)))
            }
            leg.closeSubpath()
            shape.addPath(leg)
        }
        print.ink(shape, 6 / scale, Paint.frost)
        print.fill(shape, with: .color(Paint.shade))
    }

    /// A few puffs follow the hands and feet of the angel.
    private static func trails(_ set: StageSet, _ spot: CGPoint, _ context: GraphicsContext) {
        for age in [0.05, 0.1, 0.15, 0.2] {
            let angle = swing(set.time - age).arm
            for side in [-1.0, 1.0] {
                // The yeti lies with its head to the left, so down the body is to the right.
                let hand = CGPoint(
                    x: spot.x + scale * (shoulder.y + (armLength + 10) * cos(angle)),
                    y: spot.y - scale * side * (shoulder.x + (armLength + 10) * sin(angle)))
                let opacity = 0.7 * (1 - age / 0.25)
                context.fill(.circle(hand.x, hand.y, 9 - age * 20), with: .color(.white.opacity(opacity)))
            }
        }
    }

    // MARK: The yeti's day

    private static func pose(_ set: StageSet) -> Pose? {
        let time = set.time
        let spot = bed(set)
        let edge = set.size.width
        var pose = Pose(x: spot.x, y: spot.y)
        switch time {
        case ..<peeks:
            return nil
        case ..<steps:
            // The body stays behind the edge and only the head and one hand come out.
            let rise = smooth(along(time, peeks, peeks + 1))
            pose.x = edge + 340 - 240 * rise
            let glance = along(time, looks, steps)
            pose.headLean = -105 - 42 * sin(glance * .pi)
            pose.headTilt = -0.15 + 0.12 * sin(glance * 2 * .pi)
            pose.look = time < looks ? -0.8 : sin(glance * 2 * .pi)
            pose.leftArm = 1.65
            pose.mood = .shy
            pose.blush = 0.8
        case ..<falls:
            let walk = smooth(along(time, steps, falls))
            pose.x = edge + 100 + (spot.x - edge - 100) * walk
            pose.headLean = -105 * (1 - walk)
            pose.headTilt = -0.15 * (1 - walk)
            pose.leftArm = 1.65 * (1 - walk) + 0.1
            pose.mood = walk > 0.5 ? .happy : .shy
            pose.blush = 0.8 - 0.4 * walk
            pose.step = sin(time * 8)
            pose.y -= abs(pose.step) * 8
        case ..<lies:
            // It flops backwards with its arms in the air.
            let fall = along(time, falls, lies - 0.1)
            pose.angle = -.pi / 2 * fall * fall
            pose.leftArm = 0.1 + 1.6 * sin(fall * .pi)
            pose.rightArm = pose.leftArm
            pose.spread = 0.05 + 0.2 * sin(fall * .pi)
            pose.look = 0
            pose.mood = .shy
            pose.blush = 0.6
        case ..<rests:
            pose.angle = -.pi / 2
            let stroke = swing(time)
            pose.leftArm = stroke.arm
            pose.rightArm = stroke.arm
            pose.spread = stroke.leg
            pose.mood = .joy
            pose.blush = 0.8
            let bounce = along(time, lies - 0.1, lies + 0.25)
            pose.y -= sin(bounce * .pi) * 14
        case ..<standsUp:
            let rise = smooth(along(time, rests, standsUp))
            pose.angle = -.pi / 2 * (1 - rise)
            pose.leftArm = 0.1 + 0.8 * sin(rise * .pi)
            pose.rightArm = pose.leftArm
            pose.mood = .happy
            pose.y -= sin(rise * .pi) * 10
        default:
            // It waves, then walks off, still waving.
            let leave = along(time, waves + 0.7, leaves)
            pose.x = spot.x + (edge + 340 - spot.x) * leave
            pose.rightArm = time < waves + 1.5 ? 2.45 + 0.3 * sin(time * 9) : 0.15
            pose.look = leave > 0 ? 0.8 : 0
            pose.step = leave > 0 ? sin(time * 8) : 0
            pose.y -= abs(pose.step) * 8
            pose.mood = .happy
            pose.blush = 0.6
            if leave >= 1 { return nil }
        }
        return pose
    }

    // MARK: Drawing

    /// A soft shape whose edge is a row of fluffy tufts.
    private static func fluff(
        _ x: CGFloat, _ y: CGFloat, _ radiusX: CGFloat, _ radiusY: CGFloat, tufts: Int, depth: CGFloat
    ) -> Path {
        .blob(
            (0..<tufts * 2).map { index in
                let angle = Double(index) * .pi / Double(tufts) - .pi / 2
                let bulge = index.isMultiple(of: 2) ? 1 + depth : 1 - depth * 0.4
                return (x + CGFloat(cos(angle)) * radiusX * bulge, y + CGFloat(sin(angle)) * radiusY * bulge)
            })
    }

    /// The yeti standing and facing us. The origin is the middle of its body, so it can lie down around it.
    private static func figure(_ pose: Pose, in context: GraphicsContext) {
        for side in [-1.0, 1.0] { leg(side, pose, context) }
        context.paint(fluff(0, 8, 76, 90, tufts: 12, depth: 0.06), fur)
        context.fill(.oval(0, 30, 92, 104), with: .color(.white.opacity(0.55)))
        for (x, y) in [(-24.0, -14.0), (6, -22), (30, -10), (-14, 14), (18, 22)] {
            context.ink(.curve([(x - 7, y), (x, y + 8), (x + 7, y)]), 2, Paint.frost)
        }
        head(pose, context)
        for side in [-1.0, 1.0] { arm(side, pose, context) }
    }

    private static func leg(_ side: Double, _ pose: Pose, _ context: GraphicsContext) {
        let lift = max(0, side * pose.step) * 14
        let top = CGPoint(x: side * hip.x, y: hip.y)
        let ankle = CGPoint(
            x: top.x + side * legLength * sin(pose.spread), y: top.y + legLength * cos(pose.spread) - lift)
        context.tube(.line([(top.x, top.y), (ankle.x, ankle.y)]), 46, fur, edge: 50)
        context.paint(.oval(ankle.x + side * 4, ankle.y + 8, 68, 38), fur)
        for toe in [-1.0, 0, 1] {
            context.paint(.oval(ankle.x + side * 4 + toe * 18, ankle.y + 17, 21, 16), fur, outline: 1.4)
        }
    }

    private static func arm(_ side: Double, _ pose: Pose, _ context: GraphicsContext) {
        let angle = side < 0 ? pose.leftArm : pose.rightArm
        let start = CGPoint(x: side * shoulder.x, y: shoulder.y)
        let hand = CGPoint(
            x: start.x + side * armLength * sin(angle), y: start.y + armLength * cos(angle))
        context.tube(.line([(start.x, start.y), (hand.x, hand.y)]), 40, fur, edge: 44)
        context.ball(hand.x, hand.y, 23, fur)
    }

    private static func head(_ pose: Pose, _ context: GraphicsContext) {
        var head = context
        head.translateBy(x: pose.headLean, y: -62)
        head.rotate(by: .radians(pose.headTilt))
        for side in [-1.0, 1.0] {
            head.paint(
                .blob([
                    (side * 17, -86), (side * 22, -102), (side * 31, -112), (side * 38, -100), (side * 34, -84),
                ]), Paint.warm)
            head.paint(.circle(side * 52, -48, 13), fur)
        }
        head.paint(.blob([(-12, -90), (-5, -112), (2, -97), (9, -110), (14, -90)]), fur)
        head.paint(fluff(0, -46, 54, 48, tufts: 11, depth: 0.06), fur)
        head.paint(.oval(0, -42, 72, 56), face, outline: 1.6)
        for side in [-1.0, 1.0] {
            let eye = CGPoint(x: side * 16, y: -48)
            if pose.mood == .joy {
                head.ink(
                    .curve([(eye.x - 8, eye.y + 2), (eye.x, eye.y - 7), (eye.x + 8, eye.y + 2)]), 2.6, Paint.ice)
            } else {
                head.fill(.circle(eye.x, eye.y, 8.5), with: .color(Paint.snow))
                head.fill(.circle(eye.x + pose.look * 3.2, eye.y + 0.8, 4.6), with: .color(Paint.ink))
                head.fill(.circle(eye.x + pose.look * 3.2 - 1.4, eye.y - 1.2, 1.5), with: .color(.white))
            }
            if pose.mood == .shy {
                head.ink(.line([(side * 26, -60), (side * 9, -68)]), 2.4, Paint.ice)
            }
            head.fill(
                .oval(side * 31, -34, 17, 10), with: .color(Paint.blush.opacity(0.85 * pose.blush)))
        }
        head.paint(.oval(0, -38, 14, 9), faceLight, outline: 1)
        switch pose.mood {
        case .shy: head.ink(.curve([(-10, -26), (-2, -22), (9, -28)]), 2.2, Paint.ice)
        case .happy: head.ink(.curve([(-13, -28), (0, -19), (13, -28)]), 2.4, Paint.ice)
        case .joy:
            let mouth = Path.blob([(-15, -29), (0, -24), (15, -29), (9, -16), (0, -14), (-9, -16)])
            head.fill(mouth, with: .color(Paint.wine))
            head.fill(.oval(0, -17.5, 10, 6), with: .color(Paint.blush))
        }
    }
}
