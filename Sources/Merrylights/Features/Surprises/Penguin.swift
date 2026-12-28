import SwiftUI

/// The penguin of the sled race and of the dud.
enum Penguin {
    enum Eyes { case open, wide, bored, shut, happy }

    struct Pose {
        /// How far the flippers swing.
        var flap: Double = 0
        var headTilt: Double = 0
        var isDizzy = false
        var isSitting = false
        /// -1 to 1, the foot that is lifted while it waddles.
        var step: Double = 0
        /// Where it looks: 1 to the right, 0 at you, -1 to the left.
        var turn: Double = 1
        /// Moves the eyes up when it is negative and down when it is positive.
        var gaze: Double = 0
        var eyes = Eyes.open
        /// How far the beak is open, from 0 to 1.
        var beak: Double = 0
        /// Where the tips of the flippers are, or nil while they hang down and flap.
        var leftFlipper: CGPoint?
        var rightFlipper: CGPoint?
        /// How far the right foot kicks out. Negative numbers swing it back.
        var kick: Double = 0
        /// How black the feathers are, from 0 to 1.
        var soot: Double = 0
    }

    /// How high the middle of an upright penguin is above the snow.
    static let standHeight: CGFloat = 52

    /// A penguin on its belly, head to the right. The origin is where the belly touches the snow.
    static func slider(scarf: Color, phase: Double, in context: GraphicsContext) {
        let kick = sin(phase) * 5
        let flutter = sin(phase * 1.3)
        // Feet stick up behind, the far one first.
        for (base, lean) in [((-30.0, -12.0), -kick), ((-40.0, -14.0), kick)] {
            let tip = CGPoint(x: base.0 - 8 + lean * 0.3, y: base.1 - 24 - abs(lean) * 0.4)
            context.tube(
                .curve([(base.0, base.1), (base.0 - 4, base.1 - 12), (tip.x, tip.y)]), 6, Paint.carrot, edge: 9)
            context.paint(.oval(tip.x - 3, tip.y - 3, 17, 8), Paint.carrot, outline: 1.2)
        }
        context.paint(
            .blob([(-48, -14), (-40, -28), (-10, -35), (20, -34), (40, -26), (44, -12), (32, -2), (-8, 0), (-40, -3)]),
            Paint.iron)
        context.fill(
            .blob([(-36, -4), (-10, -2), (26, -3), (38, -10), (12, -9), (-20, -9)]), with: .color(Paint.snow))
        // The flipper lies back along the body and paddles a little.
        context.tube(
            .curve([(12, -22), (-6, -17 + flutter * 2), (-26, -9 - kick * 0.4)]), 8, Paint.iron.lighter(0.12), edge: 11)
        // The scarf streams behind.
        context.tube(
            .curve([(22, -40), (6, -45 + flutter * 3), (-12, -42 - flutter * 5), (-30, -48 + flutter * 6)]), 7, scarf,
            edge: 10)
        context.tube(.curve([(24, -42), (29, -28), (24, -14)]), 10, scarf, edge: 13)
        context.paint(.circle(42, -32, 15), Paint.iron)
        let face = Path.blob([(40, -42), (52, -38), (54, -28), (44, -20), (36, -26), (35, -38)])
        context.fill(face, with: .color(Paint.snow))
        context.eyes(47, -34, apart: 11, size: 2.4)
        context.paint(.polygon([(52, -30), (70, -27), (52, -22)]), Paint.carrot, outline: 1.2)
    }

    /// An upright penguin. The origin is the middle of its body, so it can roll over. `held` draws what it holds in front
    /// of its body, behind the flippers that hold it.
    static func standing(
        scarf: Color, pose: Pose, in context: GraphicsContext, held: (GraphicsContext) -> Void = { _ in }
    ) {
        feet(pose, in: context)
        for (side, tip) in [(-1.0, pose.leftFlipper), (1.0, pose.rightFlipper)] where tip == nil {
            let swing = side * pose.flap
            context.tube(
                .curve([(side * 29, -14), (side * 40, 2), (side * 44, 16 + swing)]), 11, Paint.iron.lighter(0.1),
                edge: 14)
        }
        let white = Paint.snow.mix(with: Paint.iron, by: 0.3 * pose.soot)
        context.paint(
            .blob([(0, -30), (-26, -22), (-33, 4), (-27, 34), (0, 44), (27, 34), (33, 4), (26, -22)]), Paint.iron)
        var belly = context
        belly.translateBy(x: (pose.turn - 1) * 2, y: 0)
        let shirt = Path.blob([(4, -14), (-16, -8), (-21, 10), (-13, 34), (4, 39), (19, 32), (24, 10), (20, -8)])
        belly.fill(shirt, with: .color(white))
        if pose.soot > 0 {
            belly.clip(to: shirt)
            smudge([(-17, 18, 11, 8), (15, 29, 13, 7), (12, 3, 7, 9)], pose, in: belly)
        }
        context.tube(.curve([(-27, -24), (0, -17), (27, -24)]), 10, scarf, edge: 13)
        context.tube(.curve([(15, -19), (22, 0), (16, 15)]), 9, scarf, edge: 12)
        if pose.soot > 0 { smudge([(-14, -20, 8, 3.5), (17, 9, 4.5, 6)], pose, in: context) }
        head(pose, white, in: context)
        held(context)
        for (side, tip) in [(-1.0, pose.leftFlipper), (1.0, pose.rightFlipper)] {
            guard let tip else { continue }
            let shoulder = CGPoint(x: side * 27, y: -13)
            let middle = shoulder.mixed(with: tip, by: 0.5)
            context.tube(
                .curve([(shoulder.x, shoulder.y), (middle.x + side * 6, middle.y + 5), (tip.x, tip.y)]), 11,
                Paint.iron.lighter(0.1), edge: 14)
        }
    }

    /// Spots of soot: the middle and the size of each one.
    private static func smudge(
        _ spots: [(CGFloat, CGFloat, CGFloat, CGFloat)], _ pose: Pose, in context: GraphicsContext
    ) {
        var path = Path()
        for (x, y, width, height) in spots {
            // Three blots that run into each other.
            for (dx, dy, size) in [(0.0, 0.0, 0.62), (0.5, -0.3, 0.36), (-0.52, 0.25, 0.3)] {
                path.addEllipse(
                    in: CGRect(
                        x: x + (dx - size) * width, y: y + (dy - size) * height, width: 2 * size * width,
                        height: 2 * size * height))
            }
        }
        context.fill(path, with: .color(Paint.iron.opacity(0.62 * pose.soot)))
    }

    private static func feet(_ pose: Pose, in context: GraphicsContext) {
        let footY: CGFloat = pose.isSitting ? 40 : 47
        let feet: [(CGFloat, CGFloat, CGFloat)] =
            pose.isSitting
            ? [(26, footY + 2, 28), (44, footY - 1, 24)]
            : [(-13, footY - max(0, pose.step) * 6, 25), (13, footY - max(0, -pose.step) * 6, 25)]
        for (index, foot) in feet.enumerated() {
            guard index == 1, pose.kick != 0 else {
                context.paint(.oval(foot.0, foot.1, foot.2, 11), Paint.carrot, outline: 1.3)
                continue
            }
            let tip = CGPoint(x: 13 + 40 * pose.kick, y: 44 - 16 * abs(pose.kick))
            context.tube(.line([(12, 36), (tip.x, tip.y)]), 7, Paint.carrot, edge: 9.6)
            var sole = context
            sole.translateBy(x: tip.x, y: tip.y)
            sole.rotate(by: .radians(-0.9 * pose.kick))
            sole.paint(.oval(3, 0, 27, 12), Paint.carrot, outline: 1.3)
        }
    }

    private static func head(_ pose: Pose, _ white: Color, in context: GraphicsContext) {
        var head = context
        head.translateBy(x: 0, y: -26)
        head.rotate(by: .radians(pose.headTilt))
        if pose.soot > 0 {
            // The feathers stand on end.
            for (x, lean) in [(-9.0, -9.0), (0, 1), (8, 9)] {
                head.paint(.polygon([(x - 5, -40), (x + lean, -56), (x + 5, -40)]), Paint.iron, outline: 1.4)
            }
        }
        head.paint(.circle(0, -20, 24), Paint.iron)
        // The face moves over the head when it turns.
        let middle = 6 * pose.turn
        var face = head
        face.translateBy(x: middle - 6 + (pose.turn < 0 ? -4 * pose.turn : 0) - (1 - abs(pose.turn)) * 2, y: 0)
        face.fill(.blob([(4, -32), (-12, -28), (-15, -16), (4, -8), (19, -16), (16, -28)]), with: .color(white))
        if pose.soot > 0 {
            smudge([(-9, -11, 7, 5), (14, -26, 7, 6)], pose, in: face)
            // It had its eyes shut.
            for side in [-1.0, 1] { head.fill(.circle(middle + side * 7.5, -22, 7.6), with: .color(Paint.snow)) }
        }
        eyes(at: CGPoint(x: middle, y: -22 + pose.gaze * 3), pose, in: head)
        beak(at: middle, pose, in: head)
    }

    private static func eyes(at middle: CGPoint, _ pose: Pose, in head: GraphicsContext) {
        guard !pose.isDizzy, pose.eyes != .open else {
            head.eyes(
                middle.x, middle.y, apart: 15, size: 2.8, closedLeft: pose.isDizzy, closedRight: pose.isDizzy)
            return
        }
        for side in [-1.0, 1] {
            let x = middle.x + side * 7.5
            let y = middle.y
            switch pose.eyes {
            case .open, .happy: head.ink(.curve([(x - 4, y + 1.6), (x, y - 2.6), (x + 4, y + 1.6)]), 1.8)
            case .shut: head.ink(.line([(x + side * 3.6, y - 3), (x - side * 2.4, y), (x + side * 3.6, y + 3)]), 1.7)
            case .wide:
                head.fill(.circle(x, y - 1, 6), with: .color(.white))
                head.ink(.circle(x, y - 1, 6), 1.3)
                head.fill(.circle(x + pose.turn * 1.6, y - 1 + pose.gaze * 1.8, 2.3), with: .color(Paint.ink))
            case .bored:
                let white = Path.circle(x, y - 1, 6)
                head.fill(white, with: .color(.white))
                head.fill(.circle(x + pose.turn * 1.6, y + 0.6, 2.5), with: .color(Paint.ink))
                var lid = head
                lid.clip(to: .box(x - 7, y - 8, 14, 7))
                lid.fill(white, with: .color(Paint.shade))
                head.ink(white, 1.3)
                head.ink(.line([(x - 5.8, y - 1), (x + 5.8, y - 1)]), 1.7)
            }
        }
    }

    private static func beak(at middle: CGFloat, _ pose: Pose, in head: GraphicsContext) {
        let gape = pose.beak * 7
        guard abs(pose.turn) > 0.4 else {
            if gape > 0.5 { head.paint(.oval(middle, -11 + gape * 0.4, 11, 5 + gape), Paint.wine, outline: 1.2) }
            head.paint(.polygon([(middle - 7, -16), (middle + 7, -16), (middle, -8)]), Paint.carrot, outline: 1.2)
            return
        }
        var beak = head
        if pose.turn < 0 { beak.scaleBy(x: -1, y: 1) }
        if gape > 0.5 {
            beak.paint(.polygon([(5, -13), (21, -9 + gape), (5, -7 + gape * 0.5)]), Paint.carrot, outline: 1.2)
        }
        beak.paint(.polygon([(5, -17), (24, -14 - gape * 0.5), (5, -9)]), Paint.carrot, outline: 1.2)
    }
}
