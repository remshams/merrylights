import SwiftUI

/// The hamster that eats the twelve grapes, or so it says. Its cheeks hold any number of them.
enum Hamster {
    enum Eyes { case open, wide, happy, squeezed }
    enum Mouth { case smile, open, shut }

    struct Pose {
        /// Where it stands.
        var place = CGPoint.zero
        var angle = 0.0
        /// 1 is in front, less is farther back.
        var size = 1.0
        /// 1 is its normal height, less is squashed.
        var stretch = 1.0
        /// -1 to 1 for left to right, and for up to down.
        var gaze = CGPoint.zero
        /// Grows while it walks.
        var stride: Double?
        /// The hands, measured from its feet.
        var leftHand = CGPoint(x: -24, y: -44)
        var rightHand = CGPoint(x: 24, y: -44)
        var eyes = Eyes.open
        var mouth = Mouth.smile
        /// How many grapes are in each cheek. Between two numbers while a cheek swells.
        var left = 0.0
        var right = 0.0
        /// Moves the cheeks against the head, so that they lag behind and swing.
        var sway = CGPoint.zero
        /// How flat something presses the cheeks from below, from 0 to 1.
        var press = 0.0
        /// How narrow each cheek is pressed, from 0 to 1.
        var leftSqueeze = 0.0
        var rightSqueeze = 0.0
        /// How deep the edges of the doorway cut into the cheeks, from 0 to 1.
        var pinch = 0.0
        /// How far those edges are from its middle.
        var jamb: CGFloat = 80
        var hasRightArm = true
        var hasHat = true
        /// Brows and sweat, from 0 to 1.
        var worry = 0.0

        /// How full both cheeks are, from 0 to 1.
        var fullness: Double { min(1, (left + right) / Double(GrapeMeal.count)) }
    }

    /// Where a grape goes in.
    static let mouth = CGPoint(x: 0, y: -92)
    /// The top of its head, between the ears.
    static let crown = CGPoint(x: 0, y: -158)
    /// Where a grape lands on its hat.
    static let hatTip = CGPoint(x: 0, y: -212)
    static let hat = PartyHat(base: 40, width: 30, height: 40, paper: Color(hex: 0x2D8CFF), dots: Paint.gold)
    static let hatSize: CGFloat = 74
    static let coat = Color(hex: 0xEBA24C)

    static let grape = Color(hex: 0x9CCB3B)

    private static let paw = Color(hex: 0xF7A9A0)
    private static let cream = Color(hex: 0xFFF1D8)
    /// The middle of its head.
    private static let face: CGFloat = -112

    /// How many grapes a cheek holds.
    private static let pouchful = GrapeMeal.count / 2

    /// The radius of a cheek with this many grapes. The first ones show the most.
    private static func radius(of grapes: Double) -> CGFloat { 13 + 66 * pow(grapes / Double(pouchful), 0.62) }

    private struct Cheek {
        /// -1 for the cheek on the left in the picture and 1 for the other.
        let side: Double
        let grapes: Double
        let squeeze: Double
        let center: CGPoint
        let width: CGFloat
        let height: CGFloat
    }

    private static func cheek(_ side: Double, _ pose: Pose) -> Cheek {
        let (grapes, squeeze) = side < 0 ? (pose.left, pose.leftSqueeze) : (pose.right, pose.rightSqueeze)
        let radius = radius(of: grapes)
        let x = 30 + 0.64 * radius
        let center = CGPoint(
            x: side * (x + (34 - x) * squeeze) + pose.sway.x * radius * 0.2,
            y: face + 13 + radius * 0.22 + pose.sway.y * radius * 0.2 - pose.press * 12)
        let width = radius * 2 * (1 - 0.18 * pose.press)
        return Cheek(
            side: side, grapes: grapes, squeeze: squeeze, center: center, width: width + (62 - width) * squeeze,
            height: radius * 1.74 * (1 + 0.16 * pose.press))
    }

    static func draw(_ pose: Pose, in context: GraphicsContext) {
        body(pose, in: context)
        head(pose, in: context)
    }

    // MARK: Body

    static func body(_ pose: Pose, in context: GraphicsContext) {
        context.paint(.oval(-40, -22, 16, 13), coat.lighter(0.3), outline: 1.6)
        for side in [-1.0, 1] { foot(side, pose, in: context) }
        let shape = Path.blob([
            (0, -98), (-28, -88), (-43, -52), (-40, -18), (-20, -4), (0, -3), (20, -4), (40, -18), (43, -52),
            (28, -88),
        ])
        context.paint(shape, coat, outline: 1.8)
        var belly = context
        belly.clip(to: shape)
        belly.fill(.oval(0, -38, 58, 74), with: .color(cream))
    }

    private static func foot(_ side: CGFloat, _ pose: Pose, in context: GraphicsContext) {
        let phase = pose.stride.map { $0 + (side > 0 ? 0 : .pi) }
        let x = side * 20 + 10 * (phase.map { sin($0) } ?? 0)
        let y = -5 - 8 * max(0, phase.map { cos($0) } ?? 0)
        self.foot(at: CGPoint(x: x, y: y), side, in: context)
    }

    static func foot(at place: CGPoint, _ side: CGFloat, in context: GraphicsContext) {
        var foot = context
        foot.translateBy(x: place.x, y: place.y)
        foot.paint(.blob([(-13, 5), (-14, -2), (-4, -8), (8, -7), (15, -1), (14, 5)]), paw, outline: 1.6)
        for toe in [-6.0, 0, 6] { foot.ink(.line([(toe + side * 3, 1), (toe + side * 3, 5)]), 1.2) }
    }

    /// The arms of a full hamster reach around the cheeks from below.
    private static func arm(_ side: CGFloat, _ pose: Pose, in context: GraphicsContext) {
        let hand = side < 0 ? pose.leftHand : pose.rightHand
        let shoulder = CGPoint(x: side * (32 - 4 * pose.fullness), y: -76 + 50 * pose.fullness)
        let elbow = shoulder.mixed(with: hand, by: 0.5)
        // A raised arm bends outwards.
        let bend = CGPoint(x: elbow.x + side * (9 + 0.3 * max(0, shoulder.y - hand.y - 40)), y: elbow.y + 6)
        context.paint(sleeve(from: shoulder, over: bend, to: hand), coat, outline: 1.8)
        self.hand(at: hand, in: context)
    }

    /// An arm that is thick at the shoulder and thin at the hand.
    static func sleeve(from shoulder: CGPoint, over bend: CGPoint, to hand: CGPoint) -> Path {
        let steps = stride(from: 0.0, through: 1, by: 0.1).map { way in
            let (first, second) = (shoulder.mixed(with: bend, by: way), bend.mixed(with: hand, by: way))
            let angle = atan2(second.y - first.y, second.x - first.x)
            let half = 9.5 - 3.5 * way
            let point = first.mixed(with: second, by: way)
            return (point: point, side: CGPoint(x: -sin(angle) * half, y: cos(angle) * half))
        }
        return .polygon(
            steps.map { ($0.point.x + $0.side.x, $0.point.y + $0.side.y) }
                + steps.reversed().map { ($0.point.x - $0.side.x, $0.point.y - $0.side.y) }
        ).union(.circle(shoulder.x, shoulder.y, 9.5))
    }

    static func hand(at hand: CGPoint, in context: GraphicsContext) {
        for finger in [-6.0, 0, 6] { context.paint(.circle(hand.x + finger, hand.y - 6, 3.6), paw, outline: 1.4) }
        context.paint(.circle(hand.x, hand.y, 8), paw, outline: 1.4)
        context.fill(.circle(hand.x, hand.y - 2, 6.2), with: .color(paw))
    }

    // MARK: Head

    /// Also draws the arms, because the hands are in front of the face.
    static func head(_ pose: Pose, in context: GraphicsContext) {
        for side in [-1.0, 1] {
            let ear = CGPoint(x: side * 34, y: face - 36)
            context.paint(.circle(ear.x, ear.y, 16), coat, outline: 1.8)
            context.fill(.circle(ear.x + side, ear.y + 1, 9.5), with: .color(paw))
        }
        if pose.hasHat {
            context.picture(at: CGPoint(x: crown.x, y: crown.y - 11 * pose.fullness), size: hatSize) {
                hat.draw(in: $0)
            }
        }
        // The forehead stays above the cheeks.
        let skull = Path.oval(0, face - 5 * pose.fullness, 100, 88 + 12 * pose.fullness)
        let cheeks = [-1.0, 1].map { cheek($0, pose) }
        let whole = cheeks.reduce(skull) { $0.union(pouch($1)) }
        let dents = dents(cheeks, pose)
        let shape = dents.reduce(whole) { $0.subtracting($1.notch) }
        context.paint(shape, coat, outline: 0)
        fur(cheeks, inside: shape, context)
        context.ink(shape, 1.9)
        for dent in dents { context.ink(dent.crease, 1.7) }
        features(pose, context)
        for side in pose.hasRightArm ? [-1.0, 1] : [-1] { arm(side, pose, in: context) }
    }

    private static func pouch(_ cheek: Cheek) -> Path {
        let (center, width, height) = (cheek.center, cheek.width, cheek.height)
        let size = min(width, height) * 0.23 * StageSet.ease(1.5, 5, at: cheek.grapes) * (1 - 0.9 * cheek.squeeze)
        // The outer grapes make dents.
        return [-0.85, -0.1, 0.65].reduce(.oval(center.x, center.y, width, height)) { path, angle in
            path.union(
                .circle(
                    center.x + cheek.side * cos(angle) * (width / 2 - size * 0.84),
                    center.y + sin(angle) * (height / 2 - size * 0.84), size))
        }
    }

    /// Where the edges of the doorway cut into the cheeks, from above and from below.
    private static func dents(_ cheeks: [Cheek], _ pose: Pose) -> [(notch: Path, crease: Path)] {
        guard pose.pinch > 0.05 else { return [] }
        return cheeks.flatMap { cheek in
            let (side, center, width, height) = (cheek.side, cheek.center, cheek.width, cheek.height)
            let x = side * pose.jamb
            let way = (x - center.x) / (width / 2)
            // Where the cheek ends, there is nothing to press.
            let isInside = 1 - StageSet.ease(0.4, 0.7, at: abs(way))
            guard isInside > 0.05 else { return [(notch: Path, crease: Path)]() }
            // The skin rolls into the dent from both sides.
            func rim(_ x: CGFloat) -> CGFloat {
                let way = (x - center.x) / (width / 2)
                return height / 2 * sqrt(max(0, 1 - way * way)) + 2
            }
            let depth = 20 * pose.pinch * isInside
            let reach = 24 * isInside
            return [-1.0, 1].map { end in
                let tip = center.y + end * (rim(x) - (end < 0 ? depth : depth * 0.5))
                let notch = Path { path in
                    path.move(to: CGPoint(x: x - reach, y: center.y + end * (rim(x) + 30)))
                    path.addLine(to: CGPoint(x: x - reach, y: center.y + end * rim(x - reach)))
                    path.addQuadCurve(
                        to: CGPoint(x: x, y: tip), control: CGPoint(x: x - 3, y: center.y + end * rim(x - 10)))
                    path.addQuadCurve(
                        to: CGPoint(x: x + reach, y: center.y + end * rim(x + reach)),
                        control: CGPoint(x: x + 3, y: center.y + end * rim(x + 10)))
                    path.addLine(to: CGPoint(x: x + reach, y: center.y + end * (rim(x) + 30)))
                    path.closeSubpath()
                }
                return (notch, .curve([(x, tip), (x + side * 2, tip - end * 6), (x + side * 2, tip - end * 12)]))
            }
        }
    }

    private static func fur(_ cheeks: [Cheek], inside shape: Path, _ context: GraphicsContext) {
        var fur = context
        fur.clip(to: shape)
        fur.fill(.oval(0, face + 26, 62, 50), with: .color(cream))
        for cheek in cheeks {
            let (center, width, height) = (cheek.center, cheek.width, cheek.height)
            fur.fill(
                .oval(center.x - cheek.side * width * 0.05, center.y + height * 0.22, width * 0.8, height * 0.7),
                with: .color(cream))
            fur.fill(
                .oval(center.x + cheek.side * width * 0.06, center.y, 16 + width * 0.16, 16 + height * 0.17),
                with: .color(Paint.blush.opacity(0.4 * (1 - 0.6 * cheek.squeeze))))
            bumps(cheek, fur)
        }
        fur.gloss(.oval(-22, face - 30, 30, 11), 0.35)
    }

    /// The grapes show through the skin.
    private static func bumps(_ cheek: Cheek, _ context: GraphicsContext) {
        guard cheek.grapes > 1.2 else { return }
        // Pressed together, the cheeks would only look muddy.
        let strength = 1 - 0.75 * cheek.squeeze
        for index in 0..<pouchful {
            let shows = min(1, max(0, cheek.grapes - Double(index) - 0.4) * 2) * strength
            guard shows > 0 else { continue }
            let angle = Double(index) * 2.4 + 0.6
            let way = 0.17 + 0.028 * Double(index)
            let x = cheek.center.x + cheek.side * cheek.width * (cos(angle) * way + 0.08)
            let y = cheek.center.y + sin(angle) * way * cheek.height
            context.fill(
                .circle(x, y, 14),
                with: .radialGradient(
                    Gradient(colors: [
                        .white.opacity(0.7 * shows), grape.opacity(0.25 * shows), grape.opacity(0.45 * shows),
                    ]),
                    center: CGPoint(x: x - 5, y: y - 6), startRadius: 0, endRadius: 20))
        }
    }

    // MARK: Face

    private static func features(_ pose: Pose, _ context: GraphicsContext) {
        let turn = CGPoint(x: pose.gaze.x * 6, y: face + pose.gaze.y * 3)
        eyes(pose, in: context)
        for side in [-1.0, 1] {
            let start = side * 19 + turn.x
            for line in [-1.0, 1] {
                context.ink(
                    .curve([
                        (start, turn.y + 12 + line * 2), (start + side * 14, turn.y + 11 + line * 5),
                        (start + side * 27, turn.y + 13 + line * 9),
                    ]), 1.2, Paint.cocoa.opacity(0.7))
            }
        }
        if pose.worry > 0 { worry(pose.worry, turn, context) }
        // The snout sticks out, so it turns farther than the eyes.
        let snout = turn.x * 1.2
        mouth(pose, at: CGPoint(x: snout, y: turn.y + 14), context)
        context.paint(
            .blob([(snout - 7, turn.y + 3), (snout + 7, turn.y + 3), (snout, turn.y + 10)]), Paint.pigCheek,
            outline: 1.4)
    }

    private static func worry(_ amount: Double, _ turn: CGPoint, _ context: GraphicsContext) {
        for side in [-1.0, 1] {
            context.ink(
                .line([
                    (side * 33 + turn.x, turn.y - 26), (side * 16 + turn.x, turn.y - 26 - 9 * amount),
                ]), 3.2, Paint.cocoa.opacity(amount))
        }
        for (x, height) in [(-50.0, 34.0), (52, 40)] {
            let y = turn.y - height
            context.paint(
                .blob([(x, y - 11), (x + 5.5, y + 1), (x, y + 6), (x - 5.5, y + 1)]), Paint.frost.opacity(amount),
                outline: 1.3 * amount)
        }
    }

    static func eyes(_ pose: Pose, in context: GraphicsContext) {
        for side in [-1.0, 1] {
            let place = CGPoint(
                x: side * (22 + 3 * pose.fullness) + pose.gaze.x * 6, y: face + pose.gaze.y * 3 - 9)
            eye(at: place, side, pose, context)
        }
    }

    private static func eye(at eye: CGPoint, _ side: CGFloat, _ pose: Pose, _ context: GraphicsContext) {
        switch pose.eyes {
        case .happy: context.ink(.curve([(eye.x - 9, eye.y + 4), (eye.x, eye.y - 6), (eye.x + 9, eye.y + 4)]), 3.4)
        case .squeezed:
            context.ink(
                .line([(eye.x + side * 8, eye.y - 7), (eye.x - side * 6, eye.y), (eye.x + side * 8, eye.y + 7)]), 3.4)
        case .open:
            context.fill(.oval(eye.x, eye.y, 17, 20), with: .color(Paint.ink))
            context.fill(
                .circle(eye.x - 2 + pose.gaze.x * 3.4, eye.y - 3.5 + pose.gaze.y * 3, 3.3), with: .color(.white))
            context.fill(.circle(eye.x + 3, eye.y + 4, 1.6), with: .color(.white.opacity(0.8)))
        case .wide:
            context.paint(.circle(eye.x, eye.y - 2, 14), .white, outline: 1.8)
            let pupil = CGPoint(x: eye.x + pose.gaze.x * 6, y: eye.y - 2 + pose.gaze.y * 6)
            context.fill(.circle(pupil.x, pupil.y, 6), with: .color(Paint.ink))
            context.fill(.circle(pupil.x - 2, pupil.y - 2, 2), with: .color(.white))
        }
    }

    private static func mouth(_ pose: Pose, at point: CGPoint, _ context: GraphicsContext) {
        let (x, y) = (point.x, point.y)
        func teeth(_ height: CGFloat) {
            for side in [-1.0, 1] {
                context.paint(.box(x + side * 3.2 - 3.2, y - 1, 6.4, height, round: 1.8), Paint.snow, outline: 1.1)
            }
        }
        switch pose.mouth {
        case .smile:
            teeth(7)
            context.ink(.curve([(x - 13, y - 3), (x - 7, y + 2), (x, y - 2), (x + 7, y + 2), (x + 13, y - 3)]), 2.4)
        case .open:
            context.paint(.oval(x, y + 8, 30, 28), Paint.wine, outline: 1.8)
            context.fill(.oval(x, y + 16, 18, 9), with: .color(Paint.blush))
            teeth(6)
        case .shut:
            let bend: CGFloat = pose.eyes == .happy ? 4 : -3
            context.ink(.curve([(x - 8, y + 3), (x, y + 3 + bend), (x + 8, y + 3)]), 2.6)
        }
    }
}
