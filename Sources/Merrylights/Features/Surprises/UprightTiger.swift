import SwiftUI

/// The tiger rug on its hind legs. It is still a rug: flat, made of felt, and with the scalloped edge around it.
enum UprightTiger {
    /// It is drawn looking to the right. Hands and feet are relative to its hip, before `lean` and `angle` turn them.
    struct Pose {
        /// The ground below its hip.
        var place = CGPoint.zero
        var isLeft = false
        /// The height of its hip above the ground.
        var hip = standing
        /// Turns all of it around the hip.
        var angle = 0.0
        /// Bends it forward at the hip.
        var lean = 0.0
        var nod = 0.0
        var nearFoot = CGPoint(x: 17, y: standing)
        var farFoot = CGPoint(x: -17, y: standing)
        /// The paw that carries the tray.
        var nearHand = carrying
        var farHand = behindTheBack
        /// Its eyes, its gaze, its tongue and how tipsy it is. The rest of the rug's pose has no effect here.
        var face = TigerRug.Pose()
        /// How far its tail swings up, and sideways.
        var tail = 0.4
        var wag = 0.0
        /// 0 without a bow tie. It grows a little above 1 while it snaps into place.
        var bow = 1.0

        /// Where a tray stands on its paw.
        var tray: CGPoint {
            let hand = onStage(nearHand)
            return CGPoint(x: hand.x, y: hand.y - 17)
        }

        /// Where a point of its upper body is on the stage.
        func onStage(_ point: CGPoint) -> CGPoint {
            let turn = angle + lean
            let x = point.x * cos(turn) - point.y * sin(turn)
            let y = point.x * sin(turn) + point.y * cos(turn)
            return CGPoint(x: place.x + (isLeft ? -x : x), y: place.y - hip + y)
        }

        /// Puts the feet where a step has them after the way it has come. `amount` is 0 when it stands.
        mutating func walk(stride: CGFloat, lift: CGFloat, amount: CGFloat = 1) {
            let (near, far) = Gait.feet(
                after: isLeft ? -place.x : place.x, stride: stride, lift: lift, standing: 17, amount: amount)
            let grounded = near.y == 0 ? near.x : far.x
            hip = min(hip, sqrt(UprightTiger.leg * UprightTiger.leg - grounded * grounded))
            nearFoot = CGPoint(x: near.x, y: hip + near.y)
            farFoot = CGPoint(x: far.x, y: hip + far.y)
        }
    }

    static let standing: CGFloat = 74
    static let carrying = CGPoint(x: 111, y: -92)
    static let behindTheBack = CGPoint(x: -52, y: -38)
    /// The bow tie, from the hip.
    static let collar = CGPoint(x: 5, y: -112)
    private static let leg: CGFloat = 78
    private static let nearShoulder = CGPoint(x: 30, y: -88)
    private static let farShoulder = CGPoint(x: -28, y: -88)

    static func draw(_ pose: Pose, in context: GraphicsContext) {
        var body = context
        body.translateBy(x: pose.place.x, y: pose.place.y - pose.hip)
        body.scaleBy(x: pose.isLeft ? -1 : 1, y: 1)
        body.rotate(by: .radians(pose.angle))
        var top = body
        top.rotate(by: .radians(pose.lean))

        tail(pose, body)
        arm(from: farShoulder, to: pose.farHand, bend: 1, shade: 0.12, top)
        leg(to: pose.farFoot, from: -17, hip: pose.hip, shade: 0.12, body)
        leg(to: pose.nearFoot, from: 17, hip: pose.hip, shade: 0, body)
        torso(top)
        var neck = top
        neck.translateBy(x: collar.x, y: collar.y - 4)
        neck.rotate(by: .radians(pose.nod))
        neck.translateBy(x: 5, y: -34)
        TigerRug.head(pose.face, neck)
        if pose.bow > 0 {
            var bow = top
            bow.translateBy(x: collar.x, y: collar.y + 8)
            bow.scaleBy(x: 1.5 * pose.bow, y: 1.5 * pose.bow)
            Butler.bow(in: bow)
        }
        arm(from: nearShoulder, to: pose.nearHand, bend: -1, shade: 0, top)
    }

    // MARK: Limbs

    /// Black rings around a limb.
    private static func rings(
        _ from: CGPoint, _ joint: CGPoint, _ to: CGPoint, width: CGFloat, _ context: GraphicsContext
    ) {
        for (start, end, part) in [(from, joint, 0.55), (joint, to, 0.05), (joint, to, 0.5)] {
            let place = start.mixed(with: end, by: part)
            let length = hypot(end.x - start.x, end.y - start.y)
            let (x, y) = (-(end.y - start.y) / length * width / 2, (end.x - start.x) / length * width / 2)
            // They end before the inside of the limb, like the stripes of the hide.
            context.ink(.line([(place.x + x, place.y + y), (place.x - x * 0.2, place.y - y * 0.2)]), 5)
        }
    }

    private static func arm(
        from shoulder: CGPoint, to hand: CGPoint, bend: CGFloat, shade: Double, _ context: GraphicsContext
    ) {
        let color = TigerRug.orange.darker(shade)
        let elbow = Butler.joint(shoulder, hand, half: 42, bend: bend)
        context.tube(Butler.limb(shoulder, elbow, hand), 21, color, edge: 25)
        rings(shoulder, elbow, hand, width: 21, context)
        context.ball(hand.x, hand.y, 14, TigerRug.cream.darker(shade), outline: 1.8)
        // The claws point away from the shoulder. They turn over while the paw passes it.
        let side = min(1, max(-1, (hand.x - shoulder.x) / 12))
        for toe in [-6.0, 0, 6] {
            context.ink(.line([(hand.x + side * 7, hand.y + toe), (hand.x + side * 13, hand.y + toe * 1.1)]), 1.6)
        }
    }

    private static func leg(
        to foot: CGPoint, from x: CGFloat, hip: CGFloat, shade: Double, _ context: GraphicsContext
    ) {
        let color = TigerRug.orange.darker(shade)
        let (start, ankle) = (CGPoint(x: x, y: -10), CGPoint(x: foot.x, y: foot.y - 11))
        let knee = Butler.joint(start, ankle, half: 38, bend: 1)
        context.tube(Butler.limb(start, knee, ankle), 26, color, edge: 30)
        rings(start, knee, ankle, width: 26, context)
        var paw = context
        paw.translateBy(x: ankle.x, y: ankle.y)
        paw.rotate(by: .radians(min(0.6, max(0, hip - foot.y) * 0.02)))
        paw.paint(
            .blob([(-15, 11), (-16, -3), (0, -8), (20, -4), (28, 5), (24, 12), (4, 13)]),
            TigerRug.cream.darker(shade), outline: 1.8)
        for toe in [13.0, 20] { paw.ink(.line([(toe, 3), (toe + 1, 11)]), 1.5) }
    }

    private static func tail(_ pose: Pose, _ context: GraphicsContext) {
        let (up, wag) = (pose.tail, pose.wag)
        let points = [
            CGPoint(x: -14, y: -4), CGPoint(x: -52, y: 26 - 22 * up), CGPoint(x: -92 - 8 * wag, y: 18 - 62 * up),
            CGPoint(x: -100 + 30 * up + 22 * wag, y: 6 - 118 * up),
        ]
        let path = Path.curve(points.map { ($0.x, $0.y) })
        context.tube(path, 15, TigerRug.orange, edge: 19)
        context.stroke(
            path, with: .color(Paint.ink), style: StrokeStyle(lineWidth: 15, dash: [7, 17], dashPhase: 2))
        context.ball(points[3].x, points[3].y, 10.5, Paint.ink)
    }

    // MARK: Body

    private static func torso(_ context: GraphicsContext) {
        let hide = Path.blob([
            (0, -112), (-30, -106), (-42, -84), (-42, -48), (-47, -12), (-40, 13), (-18, 20), (0, 14), (18, 20),
            (40, 13), (47, -12), (42, -48), (42, -84), (30, -106),
        ])
        TigerRug.scallops(hide, context)
        context.paint(hide, TigerRug.orange, outline: 0)
        var inside = context
        inside.clip(to: hide)
        inside.paint(
            .blob([(3, -106), (-17, -84), (-22, -44), (-20, -8), (3, 8), (26, -8), (28, -44), (23, -84)]),
            TigerRug.cream, outline: 1.3)
        for side in [-1.0, 1] {
            for (y, length) in [(-82.0, 17.0), (-61, 22), (-39, 18), (-17, 23), (3, 17)] {
                inside.fill(
                    .blob([
                        (side * 54, y - 6), (side * (50 - length), y - 1), (side * (46 - length), y + 2),
                        (side * 54, y + 6),
                    ]), with: .color(Paint.ink))
            }
        }
        context.ink(hide, 1.7)
    }
}
