import SwiftUI

/// The young butler. He walks with great dignity and loses some of it in every show.
enum Butler {
    enum Mood { case proud, shocked, relieved, careful, sly, tipsy, asleep }

    /// He is drawn looking to the right. Hands and feet are relative to his hip, before `lean` and `angle` turn them.
    struct Pose {
        /// The ground below his hip.
        var place = CGPoint.zero
        var isLeft = false
        /// The height of his hip above the ground.
        var hip = standing
        /// Turns all of him around the hip.
        var angle = 0.0
        /// Bends him forward at the hip.
        var lean = 0.0
        var nod = 0.0
        var nearFoot = CGPoint(x: 9, y: standing)
        var farFoot = CGPoint(x: -9, y: standing)
        /// Turns the near shoe, for a leg that is up in the air.
        var nearShoe = 0.0
        /// The hand that carries the tray.
        var nearHand = carrying
        var farHand = behindTheBack
        var mood = Mood.proud
        var gaze = CGPoint(x: 0.6, y: 0)
        /// How far the tails of his coat fly up.
        var flap = 0.0
        /// How many trips have ruined his looks.
        var mess = 0
        var hasPlaster = true
        /// How long the strands are that stand up once his hair is a mess. They can shoot up.
        var strands = 1.0
        /// How red the drinks have made his nose and his cheeks.
        var tipsy = 0.0
        var hasBow = true

        /// Where a tray stands on his hand.
        var tray: CGPoint {
            let hand = onStage(nearHand)
            return CGPoint(x: hand.x, y: hand.y - 15)
        }

        /// Where a point of his upper body is on the stage.
        func onStage(_ point: CGPoint) -> CGPoint {
            let turn = angle + lean
            let x = point.x * cos(turn) - point.y * sin(turn)
            let y = point.x * sin(turn) + point.y * cos(turn)
            return CGPoint(x: place.x + (isLeft ? -x : x), y: place.y - hip + y)
        }

        /// Where a point of the stage is on his upper body, for a hand that has to be there.
        func reach(_ point: CGPoint) -> CGPoint {
            let turn = angle + lean
            let (x, y) = ((point.x - place.x) * (isLeft ? -1 : 1), point.y - place.y + hip)
            return CGPoint(x: x * cos(turn) + y * sin(turn), y: y * cos(turn) - x * sin(turn))
        }

        /// Where a point of his head is on his upper body.
        func onHead(_ point: CGPoint) -> CGPoint {
            CGPoint(
                x: Butler.neck.x + point.x * cos(nod) - point.y * sin(nod),
                y: Butler.neck.y + point.x * sin(nod) + point.y * cos(nod))
        }

        /// Where his hand has to be so that something he drinks from is at his lips. `reach` is how far its rim is from
        /// his hand, and `tilt` how it is turned, seen from the stage.
        func sipping(reach: CGFloat, tilt: Double) -> CGPoint {
            let lips = onHead(CGPoint(x: 31, y: -4))
            let turn = tilt - angle - lean
            return CGPoint(x: lips.x - reach * sin(turn), y: lips.y + reach * cos(turn))
        }

        /// Puts the feet where a step has them after the way he has come, so that they never slide. `amount` is 0 when he
        /// stands.
        mutating func walk(stride: CGFloat, lift: CGFloat, amount: CGFloat = 1) {
            let (near, far) = Gait.feet(
                after: isLeft ? -place.x : place.x, stride: stride, lift: lift, standing: 9, amount: amount)
            let grounded = near.y == 0 ? near.x : far.x
            hip = min(hip, sqrt(Butler.leg * Butler.leg - grounded * grounded))
            nearFoot = CGPoint(x: near.x, y: hip + near.y)
            farFoot = CGPoint(x: far.x, y: hip + far.y)
        }

        /// Falls flat on his face. At an `amount` of 1 he lies there with his chin up. `kicking` moves his legs against
        /// each other.
        mutating func fall(_ amount: Double, kicking: CGFloat) {
            angle = 1.5 * amount
            hip = Butler.standing + (25 - Butler.standing) * amount
            nod = -0.95 * amount
            nearFoot = CGPoint(x: -4 + kicking, y: Butler.standing - 4)
            farFoot = CGPoint(x: -4 - kicking, y: Butler.standing - 4)
        }
    }

    static let standing: CGFloat = 119
    /// The radius of his hands.
    static let fist: CGFloat = 9
    /// How long he falls, and how high he flies on the way.
    static let fallTime = 0.38
    static let fallHeight: CGFloat = 62
    static let carrying = CGPoint(x: 92, y: -86)
    static let behindTheBack = CGPoint(x: -30, y: -22)
    static let shoulder = CGPoint(x: 2, y: -80)
    /// The head turns around it.
    private static let neck = CGPoint(x: 7, y: -98)
    private static let leg: CGFloat = 121

    private static let coat = Color(hex: 0x1F8A85)
    private static let trousers = Color(hex: 0x59638A)
    private static let hair = Color(hex: 0x8A4A28)

    /// `near` and `far` draw what he holds in each hand, around the hand. They are upright while he is.
    static func draw(
        _ pose: Pose, in context: GraphicsContext, near: (GraphicsContext) -> Void = { _ in },
        far: (GraphicsContext) -> Void = { _ in }
    ) {
        var body = context
        body.translateBy(x: pose.place.x, y: pose.place.y - pose.hip)
        body.scaleBy(x: pose.isLeft ? -1 : 1, y: 1)
        body.rotate(by: .radians(pose.angle))
        var top = body
        top.rotate(by: .radians(pose.lean))

        hold(far, at: pose.farHand, top)
        arm(to: pose.farHand, color: coat.darker(0.15), top)
        leg(to: pose.farFoot, from: -6, hip: pose.hip, shoe: 0, color: trousers.darker(0.15), body)
        coatTails(pose, top)
        leg(to: pose.nearFoot, from: 5, hip: pose.hip, shoe: pose.nearShoe, color: trousers, body)
        torso(pose, top)
        var neck = top
        neck.translateBy(x: self.neck.x, y: self.neck.y)
        neck.rotate(by: .radians(pose.nod))
        head(pose, neck)
        hold(near, at: pose.nearHand, top)
        arm(to: pose.nearHand, color: coat, top)
    }

    private static func hold(_ draw: (GraphicsContext) -> Void, at hand: CGPoint, _ context: GraphicsContext) {
        var thing = context
        thing.translateBy(x: hand.x, y: hand.y)
        draw(thing)
    }

    // MARK: Limbs

    /// The knee or the elbow between two points.
    static func joint(_ from: CGPoint, _ to: CGPoint, half: CGFloat, bend: CGFloat) -> CGPoint {
        let (x, y) = (to.x - from.x, to.y - from.y)
        let length = max(1, hypot(x, y))
        let out = sqrt(max(0, half * half - length * length / 4)) * bend / length
        return CGPoint(x: (from.x + to.x) / 2 + y * out, y: (from.y + to.y) / 2 - x * out)
    }

    static func limb(_ from: CGPoint, _ joint: CGPoint, _ to: CGPoint) -> Path {
        Path { path in
            path.move(to: from)
            path.addLine(to: from.mixed(with: joint, by: 0.72))
            path.addQuadCurve(to: joint.mixed(with: to, by: 0.28), control: joint)
            path.addLine(to: to)
        }
    }

    private static func arm(to hand: CGPoint, color: Color, _ context: GraphicsContext) {
        let elbow = joint(shoulder, hand, half: 50, bend: -1)
        let wrist = elbow.mixed(with: hand, by: 0.86)
        context.tube(limb(shoulder, elbow, wrist), 14, color, edge: 17.5)
        context.tube(.line([(wrist.x, wrist.y), (wrist.x, wrist.y)]), 13, Paint.snow, edge: 16)
        context.ball(hand.x, hand.y, fist, Paint.snow)
    }

    private static func leg(
        to foot: CGPoint, from x: CGFloat, hip: CGFloat, shoe turn: Double, color: Color, _ context: GraphicsContext
    ) {
        let (start, ankle) = (CGPoint(x: x, y: -4), CGPoint(x: foot.x, y: foot.y - 12))
        let knee = joint(start, ankle, half: 58, bend: 1)
        context.tube(limb(start, knee, ankle), 17, color, edge: 21)
        var shoe = context
        shoe.translateBy(x: ankle.x, y: ankle.y)
        // The toes hang down while the foot is off the ground.
        shoe.rotate(by: .radians(turn + min(0.7, max(0, hip - foot.y) * 0.022)))
        shoe.paint(
            .blob([(-11, 12), (-11, -2), (4, -4), (16, 2), (33, 5), (35, 12), (12, 13)]), Paint.iron, outline: 1.5)
        shoe.gloss(.oval(22, 6.5, 11, 2.6), 0.5)
    }

    // MARK: Clothes

    private static func coatTails(_ pose: Pose, _ context: GraphicsContext) {
        for (index, shift) in [CGFloat(-7), 6].enumerated() {
            let up = pose.flap * (index == 0 ? 1 : 0.8)
            let end = CGPoint(x: -26 + shift - 52 * up, y: 56 - 62 * up)
            context.paint(
                .blob([
                    (-14, -34), (-23 - 10 * up, 4), (end.x - 9, end.y - 5), (end.x + 2, end.y + 7),
                    (end.x + 12, end.y - 2), (-6 + shift * 0.4, 14), (4, -8),
                ]), index == 0 ? coat.darker(0.15) : coat, outline: 1.6)
        }
    }

    private static func torso(_ pose: Pose, _ context: GraphicsContext) {
        if pose.mess > 1 {
            // His shirt has come out.
            context.paint(.blob([(2, 0), (20, -2), (24, 22), (14, 17), (8, 24), (0, 18)]), Paint.snow, outline: 1.4)
        }
        context.paint(
            .blob([
                (2, -97), (-19, -90), (-25, -62), (-20, -24), (-17, 5), (0, 9), (16, 5), (20, -24), (25, -60),
                (20, -90),
            ]), coat, outline: 1.7)
        let waistcoat = Path.blob([(3, -88), (19, -86), (24, -58), (19, -22), (15, 6), (6, 5), (3, -34)])
        context.paint(waistcoat, Paint.gold, outline: 0)
        var stripes = context
        stripes.clip(to: waistcoat)
        for x in [5.0, 13, 21] { stripes.ink(.line([(x, -92), (x - 2, 8)]), 2.6, Paint.amber) }
        context.ink(waistcoat, 1.4)
        context.paint(.polygon([(3, -94), (21, -90), (14, -54)]), Paint.snow, outline: 1.3)
        context.paint(.polygon([(2, -96), (-9, -78), (-1, -72), (-4, -64), (11, -48), (5, -74)]), coat, outline: 1.4)
        for y in [-40.0, -24, -8] { context.fill(.circle(12, y, 2.2), with: .color(Paint.ink)) }
        guard pose.hasBow else { return }
        var bow = context
        bow.translateBy(x: 13, y: -90)
        bow.rotate(by: .radians(pose.mess > 1 ? 0.75 : 0.06))
        self.bow(in: bow)
    }

    /// His bow tie, with the knot on the origin.
    static func bow(in bow: GraphicsContext) {
        for side in [-1.0, 1] {
            bow.paint(.blob([(0, 0), (side * 14, -8), (side * 16, 1), (side * 13, 8)]), Paint.cranberry, outline: 1.4)
            bow.fill(.circle(side * 9, -1, 1.6), with: .color(Paint.snow))
        }
        bow.ball(0, 0, 4, Paint.cranberry, outline: 1.3)
    }

    // MARK: Head

    /// `context` has its origin at his neck.
    private static func head(_ pose: Pose, _ context: GraphicsContext) {
        context.paint(.box(-8, -12, 15, 16, round: 5), Paint.skin.darker(0.08), outline: 1.4)
        curls([(-21, -52, 12), (-25, -38, 8)], context)
        context.paint(
            .blob([
                (3, -72), (-16, -65), (-24, -44), (-22, -20), (-9, -3), (9, 3), (22, -4), (29, -22), (29, -46),
                (21, -65),
            ]), Paint.skin, outline: 1.7)
        context.paint(.oval(-19, -31, 13, 17), Paint.skin, outline: 1.5)
        context.ink(.curve([(-21, -34), (-17, -33), (-19, -27)]), 1.2)
        for x in [2.0, 26] { context.fill(.circle(x, -23, 5), with: .color(Paint.blush.opacity(0.55))) }
        if pose.tipsy > 0 {
            for x in [2.0, 26] {
                context.fill(.oval(x, -23, 15, 12), with: .color(Paint.cranberry.opacity(0.5 * pose.tipsy)))
            }
        }
        face(pose, context)
        quiff(pose, context)
        if pose.mess > 1, pose.hasPlaster {
            var plaster = context
            plaster.translateBy(x: -2, y: -56)
            plaster.rotate(by: .radians(-0.5))
            for turn in [0.0, .pi / 2] {
                plaster.rotate(by: .radians(turn))
                plaster.paint(.box(-9, -3, 18, 6, round: 3), Paint.warm, outline: 1.1)
            }
        }
    }

    private static func quiff(_ pose: Pose, _ context: GraphicsContext) {
        if pose.mess > 0 {
            for (x, y, tilt) in [(-20.0, -76.0, -9.0), (-6, -86, -5), (14, -92, 5)] {
                let (middle, tip) = (y - 12 * pose.strands, y - 18 * pose.strands)
                context.tube(.curve([(x, y), (x + tilt * 0.4, middle), (x + tilt * 1.6, tip)]), 3, hair, edge: 6)
            }
        }
        curls([(-19, -63, 10), (-8, -73, 12), (7, -80, 14), (23, -78, 12), (33, -70, 7.5)], context)
        if pose.mess > 0 {
            context.tube(.curve([(20, -70), (30, -62), (24, -53), (19, -58)]), 3.4, hair, edge: 6.4)
        }
    }

    private static func curls(_ balls: [(x: CGFloat, y: CGFloat, radius: CGFloat)], _ context: GraphicsContext) {
        for ball in balls { context.fill(.circle(ball.x, ball.y, ball.radius + 1.7), with: .color(Paint.ink)) }
        for ball in balls { context.fill(.circle(ball.x, ball.y, ball.radius), with: .color(hair)) }
        for ball in balls {
            let size = ball.radius * 0.5
            context.ink(
                .curve([(ball.x - size, ball.y), (ball.x, ball.y - size), (ball.x + size, ball.y)]), 1.6,
                hair.lighter(0.3))
        }
    }

    private static func face(_ pose: Pose, _ context: GraphicsContext) {
        for x in [5.0, 23] {
            switch pose.mood {
            case .proud, .asleep: context.ink(.curve([(x - 6, -42), (x, -38), (x + 6, -42)]), 2.6)
            case .relieved: context.ink(.curve([(x - 6, -39), (x, -46), (x + 6, -39)]), 2.6)
            case .tipsy: lidded(pose, x, edge: x < 10 ? -41 : -44, slope: 0, context)
            case .sly: lidded(pose, x, edge: -45, slope: x < 10 ? 3 : -3, context)
            case .shocked, .careful:
                let radius: CGFloat = pose.mood == .shocked ? 9.5 : 7.5
                context.fill(.circle(x, -42, radius), with: .color(.white))
                context.ink(.circle(x, -42, radius), 1.4)
                context.fill(.circle(x + pose.gaze.x * 4, -42 + pose.gaze.y * 4, 3.4), with: .color(Paint.ink))
            }
            let brow: CGFloat = pose.mood == .shocked ? -59 : pose.mood == .careful ? -54 : -52
            let slope: CGFloat = pose.mood == .careful ? (x < 10 ? -3 : 3) : pose.mood == .sly ? (x < 10 ? 5 : -5) : 0
            context.ink(.curve([(x - 7, brow + 2 - slope), (x, brow - 2), (x + 7, brow + 2 + slope)]), 3.4, hair)
        }
        if pose.mood == .shocked {
            context.paint(.oval(18, -4, 15, 13), Paint.wine, outline: 1.4)
            context.fill(.oval(18, -0.5, 9, 4), with: .color(Paint.blush))
        } else if pose.mood == .relieved || pose.mood == .sly {
            context.smile(17, -7, width: 13, depth: 5, line: 2)
        } else if pose.mood == .tipsy {
            context.paint(.blob([(9, -8), (25, -9), (22, 0), (15, 2)]), Paint.wine, outline: 1.3)
        } else if pose.mood == .asleep {
            context.paint(.oval(18, -5, 9, 8), Paint.wine, outline: 1.3)
        }
        // His pride: a moustache with two curls. The first trip costs one of them.
        let front: [(CGFloat, CGFloat)] =
            pose.mess > 0
            ? [(20, -17), (32, -15), (42, -6), (44, 6)] : [(20, -17), (33, -11), (45, -16), (45, -26), (38, -25)]
        let back: [(CGFloat, CGFloat)] =
            pose.mess > 1
            ? [(20, -17), (8, -14), (-1, -5), (-2, 6)] : [(20, -17), (8, -10), (-4, -15), (-4, -25), (3, -25)]
        for line in [back, front] { context.ink(.curve(line), 8.6) }
        for line in [back, front] { context.ink(.curve(line), 5.4, hair) }
        context.paint(
            .blob([(19, -37), (30, -36), (43, -28), (41, -19), (28, -17), (18, -21)]), Paint.skin, outline: 1.6)
        if pose.tipsy > 0 {
            context.fill(.oval(36, -26, 13, 11), with: .color(Paint.cranberry.opacity(0.75 * pose.tipsy)))
            context.gloss(.oval(33, -30, 5, 3), 0.6 * pose.tipsy)
        }
    }

    /// An eye with a lid that hangs down to `edge`, and `slope` lower on the right.
    private static func lidded(
        _ pose: Pose, _ x: CGFloat, edge: CGFloat, slope: CGFloat, _ context: GraphicsContext
    ) {
        let ball = Path.circle(x, -42, 8)
        context.fill(ball, with: .color(.white))
        context.fill(.circle(x + pose.gaze.x * 4, -41 + pose.gaze.y * 3, 3.4), with: .color(Paint.ink))
        var lid = context
        lid.clip(to: ball)
        let (left, right) = ((x - 9, edge - slope), (x + 9, edge + slope))
        lid.fill(.polygon([(x - 9, -54), (x + 9, -54), right, left]), with: .color(Paint.skin.darker(0.12)))
        lid.ink(.line([left, right]), 2)
        context.ink(ball, 1.4)
    }
}
