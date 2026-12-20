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
        figure(Pose(), in: yeti)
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
    /// How far above the bottom edge the footprints walk, which keeps them above most of the charms of the garland.
    private static let printHeight: CGFloat = 105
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

    /// Where the yeti lies down. The footprints lead there, a little to the right of the middle.
    private static func bed(_ set: StageSet) -> CGPoint {
        CGPoint(x: set.size.width * 0.74, y: set.ground - 250)
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let stage = set.mirrored(context)
        var ground = stage
        ground.opacity *= 1 - set.progress(fadeStart, leaves)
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

    /// A bare foot seen from above, toes to the right: an oval sole and five toes apart from it. This is the right
    /// foot, with the big toe on the inside. The left foot is the right one turned over.
    private static func footprint(isLeft: Bool) -> (sole: Path, toes: Path) {
        let flip: CGFloat = isLeft ? -1 : 1
        let sole = Path.blob([
            (-46, 4), (-40, -9), (-20, -11), (0, -20), (22, -25), (34, -14), (35, 8), (26, 22), (4, 22), (-22, 13),
            (-40, 14),
        ])
        var toes = Path()
        for (x, y, radius) in [(49.0, -17.0, 9.0), (61, -3, 6.0), (62, 10, 5.4), (57, 22, 4.8), (47, 31, 4.2)] {
            toes.addPath(.circle(x, y * flip, radius))
        }
        return (sole.applying(CGAffineTransform(scaleX: 1, y: flip)), toes)
    }

    /// An invisible giant walks across. Each foot dents the snow and puffs it up.
    private static func footprints(_ set: StageSet, _ context: GraphicsContext) {
        for index in 0..<printCount {
            let born = firstPrint + Double(index) * printGap
            let age = set.time - born
            guard age >= 0 else { continue }
            let spot = CGPoint(
                x: set.size.width * (0.06 + 0.8 * CGFloat(index) / CGFloat(printCount - 1)),
                y: set.ground - printHeight + (index.isMultiple(of: 2) ? -12 : 12))
            var print = context
            print.translateBy(x: spot.x, y: spot.y)
            let pop = 0.7 + 0.3 * StageSet.ease(0, 0.15, at: age)
            print.scaleBy(x: pop * 0.8, y: pop * 0.8)
            let (sole, toes) = footprint(isLeft: index.isMultiple(of: 2))
            // The rim of each dent is in shade and the floor of it catches the light.
            for dent in [sole, toes] {
                print.ink(dent, 3, Paint.frost)
                print.fill(dent, with: .color(Paint.frost))
                var floor = print
                floor.clip(to: dent)
                floor.fill(dent.offsetBy(dx: 2, dy: 3), with: .color(Paint.ice))
            }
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
        let phase = StageSet.progress(sweeps, rests, at: time) * 2 * .pi * strokes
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
        print.opacity *= set.ease(lies, lies + 0.3)
        let reach = swept(set.time)
        var shape = Path()
        var marks = Path()
        shape.addPath(Self.fluff(0, 8, 76, 90, tufts: 12, depth: 0.04))
        shape.addPath(.circle(0, -108, 50))
        for side in [-1.0, 1.0] {
            let armTop = CGPoint(x: side * shoulder.x, y: shoulder.y)
            marks.addPath(sweep(from: armTop, side: side, length: armLength + 22, sweep: reach.arm))
            let top = CGPoint(x: side * hip.x, y: hip.y)
            marks.addPath(sweep(from: top, side: side, length: legLength + 30, sweep: reach.leg))
        }
        print.ink(shape, 6 / scale, Paint.frost)
        print.fill(shape, with: .color(Paint.shade))
        // The limbs leave soft arcs in the snow.
        print.ink(marks, 13, Paint.frost)
        print.ink(marks, 8, Paint.shade)
    }

    /// The arcs a limb draws in the snow from `origin`, swinging out to `side` by `sweep` radians.
    private static func sweep(from origin: CGPoint, side: Double, length: CGFloat, sweep: Double) -> Path {
        var arcs = Path()
        guard sweep > 0.05 else { return arcs }
        for radius in [0.55, 0.8, 1.0] {
            let reach = length * radius
            for step in 0...12 {
                let angle = sweep * Double(step) / 12
                let point = CGPoint(x: origin.x + side * reach * sin(angle), y: origin.y + reach * cos(angle))
                if step == 0 { arcs.move(to: point) } else { arcs.addLine(to: point) }
            }
        }
        return arcs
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
            let rise = StageSet.ease(peeks, peeks + 1, at: time)
            pose.x = edge + 340 - 240 * rise
            let glance = StageSet.progress(looks, steps, at: time)
            pose.headLean = -105 - 42 * sin(glance * .pi)
            pose.headTilt = -0.15 + 0.12 * sin(glance * 2 * .pi)
            pose.look = time < looks ? -0.8 : sin(glance * 2 * .pi)
            pose.leftArm = 1.65
            pose.mood = .shy
            pose.blush = 0.8
        case ..<falls:
            let walk = StageSet.ease(steps, falls, at: time)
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
            let fall = StageSet.progress(falls, lies - 0.1, at: time)
            pose.angle = -.pi / 2 * fall * fall
            pose.leftArm = 0.1 + 1.6 * sin(fall * .pi)
            pose.rightArm = pose.leftArm
            pose.spread = 0.05 + 0.2 * sin(fall * .pi)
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
            let bounce = StageSet.progress(lies - 0.1, lies + 0.25, at: time)
            pose.y -= sin(bounce * .pi) * 14
        case ..<standsUp:
            let rise = StageSet.ease(rests, standsUp, at: time)
            pose.angle = -.pi / 2 * (1 - rise)
            pose.leftArm = 0.1 + 0.8 * sin(rise * .pi)
            pose.rightArm = pose.leftArm
            pose.y -= sin(rise * .pi) * 10
        default:
            // It waves, then walks off, still waving.
            let leave = StageSet.progress(waves + 0.7, leaves, at: time)
            pose.x = spot.x + (edge + 340 - spot.x) * leave
            // The arm rises from its place at the standing pose, waves, and drops back into the walk.
            let wave = 2.45 + 0.3 * sin(time * 9)
            let raised = 0.1 + (wave - 0.1) * StageSet.ease(standsUp, standsUp + 0.4, at: time)
            pose.rightArm = raised + (0.15 - raised) * StageSet.ease(waves + 1.5, waves + 1.9, at: time)
            pose.look = leave > 0 ? 0.8 : 0
            pose.step = leave > 0 ? sin(time * 8) : 0
            pose.y -= abs(pose.step) * 8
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
