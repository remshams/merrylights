import SwiftUI

/// The mouse with the fuse. It wears a warning vest and goggles, because safety comes first.
enum Mouse {
    enum Eyes { case open, wide, bored, happy, asleep, squeezed, peeking, dizzy }
    enum Mouth { case smile, grin, worry, gasp, yawn }

    struct Pose {
        /// Where the mouse stands or sits.
        var place = CGPoint.zero
        var angle = 0.0
        /// 1 is its normal height, less is squashed.
        var stretch = 1.0
        /// -1 to 1 for left to right, and for up to down.
        var gaze = CGPoint.zero
        /// How far the head tilts, in radians.
        var tilt = 0.0
        /// Grows while the mouse walks.
        var stride: Double?
        /// How wide its steps are.
        var pace = 12.0
        /// How much longer the legs are than usual, when it runs for its life.
        var legs = 0.0
        /// The hands, measured from the feet.
        var leftHand = resting.left
        var rightHand = resting.right
        var eyes = Eyes.open
        var mouth = Mouth.smile
        var isSitting = false
        /// Swings the feet while it sits.
        var dangle = 0.0
        /// 0 has the goggles on the forehead, 1 over the eyes.
        var goggles = 0.0
        /// How black the explosion made it, from 0 to 1. The goggles kept the eyes clean.
        var soot = 0.0
        /// Moves the tail.
        var tail = 0.0
    }

    static let resting = (left: CGPoint(x: -34, y: -34), right: CGPoint(x: 34, y: -34))

    private static let fur = Color(hex: 0xBCA491)
    private static let belly = Color(hex: 0xEFE2D3)
    private static let pink = Color(hex: 0xF4A9A6)
    private static let vest = Color(hex: 0xFF7A1F)
    private static let stripe = Color(hex: 0xF4F08A)
    fileprivate static let sootColor = Color(hex: 0x37323A)

    /// Draws the mouse with its feet at the origin, about 160 points high with its ears.
    static func draw(_ pose: Pose, in context: GraphicsContext) {
        let fur = fur.mix(with: sootColor, by: pose.soot)
        let wag = sin(pose.tail) * 7
        let ground = context
        var context = context
        context.translateBy(x: 0, y: -pose.legs)
        context.tube(
            .curve([
                (-18, -14), (-40, -8), (-60, -16 + wag * 0.4), (-66, -36 + wag), (-54, -50 + wag),
                (-58, -66 + wag * 1.4),
            ]), 4.2, pink.mix(with: sootColor, by: pose.soot * 0.7), edge: 7.4)
        arm(from: CGPoint(x: -19, y: -58), to: pose.leftHand, fur, pose, in: context)
        for side in [-1.0, 1] { leg(side, fur, pose, in: ground) }
        body(fur, pose, in: context)
        arm(from: CGPoint(x: 20, y: -58), to: pose.rightHand, fur, pose, in: context)
        head(fur, pose, in: context)
        // Hands in front of the face or in the ears are on top of it.
        for hand in [pose.leftHand, pose.rightHand] where hand.y < -78 {
            paw(at: hand, pose, in: context)
        }
    }

    private static func body(_ fur: Color, _ pose: Pose, in context: GraphicsContext) {
        let shape = Path.blob([(0, -72), (-22, -66), (-33, -36), (-28, -12), (0, -6), (28, -12), (33, -36), (22, -66)])
        context.paint(shape, fur, outline: 1.8)
        context.fill(.oval(3, -28, 36, 38), with: .color(belly.mix(with: sootColor, by: pose.soot * 0.8)))
        var inside = context
        inside.clip(to: shape)
        let cloth = vest.mix(with: sootColor, by: pose.soot * 0.55)
        for side in [-1.0, 1] {
            inside.paint(
                .blob([(side * 8, -76), (side * 13, -52), (side * 17, -20), (side * 40, -18), (side * 42, -76)]), cloth,
                outline: 1.5)
            inside.ink(
                .curve([(side * 13, -36), (side * 26, -34), (side * 38, -37)]), 7,
                stripe.mix(with: sootColor, by: pose.soot * 0.5))
        }
        context.ink(shape, 1.8)
    }

    private static func arm(
        from shoulder: CGPoint, to hand: CGPoint, _ fur: Color, _ pose: Pose, in context: GraphicsContext
    ) {
        let elbow = shoulder.mixed(with: hand, by: 0.5)
        let bend: CGFloat = shoulder.x < 0 ? -7 : 7
        context.tube(
            .curve([(shoulder.x, shoulder.y), (elbow.x + bend, elbow.y + 6), (hand.x, hand.y)]), 10, fur, edge: 13.4)
        paw(at: hand, pose, in: context)
    }

    private static func paw(at hand: CGPoint, _ pose: Pose, in context: GraphicsContext) {
        context.paint(.circle(hand.x, hand.y, 7.6), pink.mix(with: sootColor, by: pose.soot * 0.6), outline: 1.5)
    }

    private static func leg(_ side: CGFloat, _ fur: Color, _ pose: Pose, in context: GraphicsContext) {
        let foot = pink.mix(with: sootColor, by: pose.soot * 0.6)
        if pose.isSitting {
            // They swing in turns.
            let kick = sin(pose.dangle + (side > 0 ? 0 : .pi)) * 11
            context.tube(.curve([(side * 12, -14), (side * 27, -5), (side * 24 + kick, 25)]), 12, fur, edge: 15.4)
            context.paint(.oval(side * 24 + kick * 1.3 + 5, 32, 27, 12), foot, outline: 1.6)
            return
        }
        let phase = pose.stride.map { $0 + (side > 0 ? 0 : .pi) }
        let x = side * 15 + pose.pace * (phase.map { sin($0) } ?? 0)
        let lift = (pose.pace * 0.75 + pose.legs * 0.4) * max(0, phase.map { cos($0) } ?? 0)
        context.tube(
            .curve([
                (side * 13, -18 - pose.legs), ((side * 13 + x) / 2 + pose.legs * 0.9, -11 - pose.legs / 2 - lift),
                (x, -7 - lift),
            ]), 12, fur, edge: 15.4)
        context.paint(.oval(x + 5, -5 - lift, 28, 11), foot, outline: 1.6)
    }

    /// An arm of a mouse that is out of sight.
    static func drawArm(
        from shoulder: CGPoint, to hand: CGPoint, soot: Double, scale: CGFloat, in context: GraphicsContext
    ) {
        let fur = fur.mix(with: sootColor, by: soot)
        context.tube(.line([(shoulder.x, shoulder.y), (hand.x, hand.y)]), 10 * scale, fur, edge: 13.4 * scale)
        context.paint(
            .circle(hand.x, hand.y, 7.6 * scale), pink.mix(with: sootColor, by: soot * 0.6), outline: 1.5)
    }

    /// A leg of a mouse that is out of sight.
    static func drawFoot(from hip: CGPoint, to foot: CGPoint, soot: Double, in context: GraphicsContext) {
        context.tube(
            .line([(hip.x, hip.y), (foot.x, foot.y)]), 12, fur.mix(with: sootColor, by: soot), edge: 15.4)
        context.paint(.oval(foot.x + 5, foot.y, 30, 13), pink.mix(with: sootColor, by: soot * 0.6), outline: 1.6)
    }

    // MARK: Head

    private static func head(_ fur: Color, _ pose: Pose, in context: GraphicsContext) {
        var head = context
        head.translateBy(x: 0, y: -72)
        head.rotate(by: .radians(pose.tilt + pose.gaze.x * 0.06))
        head.translateBy(x: 0, y: -24)
        let turn = pose.gaze.x * 9
        let perk: CGFloat = pose.eyes == .wide ? 6 : pose.eyes == .asleep ? -7 : 0
        for side in [-1.0, 1] {
            // The ears stay behind when the face turns.
            let ear = CGPoint(x: side * 35 - turn * 0.5, y: -28 - perk)
            head.paint(.circle(ear.x, ear.y, 24), fur, outline: 1.9)
            head.paint(
                .circle(ear.x + side * 1.5, ear.y + 1, 15.5), pink.mix(with: sootColor, by: pose.soot * 0.6), outline: 0
            )
        }
        head.paint(
            .blob([(0, -36), (-30, -28), (-43, 0), (-32, 23), (0, 31), (32, 23), (43, 0), (30, -28)]), fur,
            outline: 1.9)
        strap(pose, in: head)
        for side in [-1.0, 1] {
            head.fill(.circle(side * 30 + turn * 0.5, 11, 7.5), with: .color(pink.opacity(0.7 * (1 - pose.soot))))
        }
        muzzle(at: turn * 1.7, pose, in: head)
        for side in [-1.0, 1] {
            if pose.soot > 0, pose.goggles < 0.5 {
                head.fill(.circle(side * 17 + turn, -8, 15.5), with: .color(Self.fur.lighter(0.15)))
            }
            eye(side, at: side * 17 + turn, pose, in: head)
        }
        goggles(at: turn, pose, in: head)
    }

    private static func muzzle(at x: CGFloat, _ pose: Pose, in head: GraphicsContext) {
        for side in [-1.0, 1] {
            for (index, slope) in [-6.0, 0, 6].enumerated() {
                let start = CGPoint(x: x + side * 15, y: 11 + slope * 0.4)
                let droop = pose.eyes == .asleep ? 5.0 : 0
                head.ink(
                    .curve([
                        (start.x, start.y), (start.x + side * 17, start.y + slope * 0.7 - 1),
                        (start.x + side * (index == 1 ? 34 : 29), start.y + slope * 1.7 + droop),
                    ]), 1.3)
            }
        }
        mouth(pose.mouth, at: x, in: head)
        head.paint(.oval(x, 9, 38, 22), belly.mix(with: sootColor, by: pose.soot * 0.75), outline: 1.5)
        head.paint(.oval(x, 1.5, 15, 11), Color(hex: 0xE8697A), outline: 1.6)
        head.gloss(.oval(x - 2.5, -0.5, 5, 3), 0.7)
        if pose.mouth == .smile { head.smile(x, 13, width: 16, depth: 4, line: 1.8) }
    }

    private static func mouth(_ mouth: Mouth, at x: CGFloat, in head: GraphicsContext) {
        func teeth(_ y: CGFloat) {
            for side in [-1.0, 1] { head.paint(.box(x + side * 3.5 - 3.5, y, 7, 9, round: 2), .white, outline: 1.2) }
        }
        switch mouth {
        case .smile: teeth(17)
        case .grin:
            head.paint(
                .blob([(x - 18, 14), (x, 18), (x + 18, 14), (x + 11, 28), (x - 11, 28)]), Paint.wine, outline: 1.7)
            teeth(17)
        case .worry: head.ink(.curve([(x - 11, 25), (x - 4, 22), (x + 4, 26), (x + 11, 23)]), 2.2)
        case .gasp:
            head.paint(.oval(x, 25, 15, 17), Paint.wine, outline: 1.7)
        case .yawn:
            head.paint(.oval(x, 27, 24, 27), Paint.wine, outline: 1.7)
            head.fill(.oval(x, 35, 14, 9), with: .color(Color(hex: 0xE8697A)))
            teeth(16)
        }
    }

    private static func eye(_ side: Double, at x: CGFloat, _ pose: Pose, in head: GraphicsContext) {
        let y: CGFloat = -8
        let isShut = pose.eyes == .squeezed || pose.eyes == .peeking && side < 0
        switch pose.eyes {
        case .happy: head.ink(.curve([(x - 8, y + 3), (x, y - 6), (x + 8, y + 3)]), 3.2)
        case .asleep: head.ink(.curve([(x - 8, y), (x, y + 5), (x + 8, y)]), 3)
        case .dizzy:
            head.fill(.circle(x, y, 13), with: .color(.white))
            head.ink(.circle(x, y, 13), 1.6)
            head.ink(
                .curve(
                    (0...14).map { step in
                        let angle = Double(step) * 0.8 + pose.tail
                        return (x + cos(angle) * Double(step) * 0.75, y + sin(angle) * Double(step) * 0.75)
                    }), 1.8)
        case _ where isShut:
            head.ink(.line([(x + side * 7, y - 6), (x - side * 5, y), (x + side * 7, y + 6)]), 3)
        default:
            let isWide = pose.eyes == .wide
            let white = Path.oval(x, y, isWide ? 23 : 17, isWide ? 26 : 20)
            head.fill(white, with: .color(.white))
            head.ink(white, 1.6)
            let pupil = CGPoint(x: x + pose.gaze.x * 4, y: y + pose.gaze.y * 5)
            head.fill(.circle(pupil.x, pupil.y, isWide ? 4.8 : 5.8), with: .color(Paint.ink))
            head.fill(.circle(pupil.x - 1.8, pupil.y - 2, 1.8), with: .color(.white))
            guard pose.eyes == .bored else { return }
            var lid = head
            lid.clip(to: .box(x - 12, y - 14, 24, 13))
            lid.paint(white, fur.darker(0.1), outline: 1.6)
            head.ink(.line([(x - 9, y - 1), (x + 9, y - 1)]), 2)
        }
    }

    // MARK: Goggles

    /// How far the goggles sit above the eyes.
    private static func lift(_ pose: Pose) -> CGFloat { -8 - 20 * (1 - pose.goggles) }

    private static func strap(_ pose: Pose, in head: GraphicsContext) {
        let y = lift(pose)
        let half: CGFloat = pose.goggles > 0.5 ? 42 : 33
        head.tube(.curve([(-half, y + 3), (0, y - 1), (half, y + 3)]), 6, Paint.cocoa, edge: 9)
    }

    private static func goggles(at turn: CGFloat, _ pose: Pose, in head: GraphicsContext) {
        let y = lift(pose)
        let size = 13 + 3.5 * pose.goggles
        head.tube(.line([(turn - 4, y), (turn + 4, y)]), 4, Paint.amber, edge: 7)
        for side in [-1.0, 1] {
            let x = side * (14 + 3 * pose.goggles) + turn
            let glass = Path.circle(x, y, size)
            // Over the eyes the glass is clear.
            head.fill(glass, with: .color(Color(hex: 0x7FD6DA).opacity(0.85 - 0.6 * pose.goggles)))
            head.gloss(.blob([(x - 8, y - 2), (x - 3, y - 9), (x, y - 9), (x - 6, y + 2)]), 0.65)
            head.ink(glass, 6.4)
            head.ink(glass, 3.4, Paint.amber.lighter(0.1))
        }
    }
}

extension Cloud {
    /// The bang in the box, which also colors the mouse.
    static let soot = Cloud(
        shade: Mouse.sootColor, body: Color(hex: 0x57505C), shine: Color(hex: 0x665E6C), thins: true)
}
