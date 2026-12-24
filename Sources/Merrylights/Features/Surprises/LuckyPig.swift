import MerryCore
import SwiftUI

/// The lucky pig in full size, with arms and legs that move. The charm of the garland is its portrait.
enum LuckyPig {
    enum Eyes { case open, wide, happy }
    enum Mouth { case smile, grin, laugh, gasp, worry }

    struct Pose {
        /// Where the pig stands or sits.
        var place = CGPoint.zero
        var angle = 0.0
        /// 1 is its normal height, less is squashed.
        var stretch = 1.0
        /// -1 to 1 for left to right, and for up to down.
        var gaze = CGPoint.zero
        /// Grows while the pig walks.
        var stride: Double?
        /// The hands, measured from the feet. The left one is behind the body, unless it is in front of the face.
        var leftHand = CGPoint(x: -44, y: -50)
        var rightHand = CGPoint(x: 44, y: -50)
        var eyes = Eyes.open
        var mouth = Mouth.smile
        var isSitting = false
        /// How much foam is on its head, from 0 to 1.
        var foam = 0.0
    }

    /// Draws the pig with its feet at the origin, a little over 180 points high.
    static func draw(_ pose: Pose, in context: GraphicsContext) {
        context.tube(
            .curve([(-42, -44), (-56, -46), (-60, -56), (-52, -60), (-50, -52), (-62, -50), (-68, -58)]), 3.6,
            Paint.pig,
            edge: 6.5)
        let leftShoulder = CGPoint(x: -26, y: -84)
        let coversItsFace = pose.leftHand.x > -30
        if !coversItsFace { arm(from: leftShoulder, to: pose.leftHand, in: context) }
        for side in [-1.0, 1] { leg(side, pose, in: context) }
        context.paint(
            .blob([(0, -100), (-30, -92), (-47, -58), (-40, -22), (0, -12), (40, -22), (47, -58), (30, -92)]),
            Paint.pig,
            outline: 1.8)
        context.fill(.oval(4, -50, 58, 58), with: .color(Paint.pig.lighter(0.4)))
        context.ink(.line([(4, -36), (4, -33)]), 2.4, Paint.hoof)
        head(pose, in: context)
        if coversItsFace { arm(from: leftShoulder, to: pose.leftHand, in: context) }
        arm(from: CGPoint(x: 30, y: -84), to: pose.rightHand, in: context)
    }

    private static func arm(from shoulder: CGPoint, to hand: CGPoint, in context: GraphicsContext) {
        let elbow = shoulder.mixed(with: hand, by: 0.5)
        let bend: CGFloat = hand.x >= 0 ? 6 : -6
        let path = Path.curve([(shoulder.x, shoulder.y), (elbow.x + bend, elbow.y + 8), (hand.x, hand.y)])
        context.tube(path, 15, Paint.pig, edge: 18.5)
        context.paint(.circle(hand.x, hand.y, 10.5), Paint.hoof)
    }

    private static func leg(_ side: CGFloat, _ pose: Pose, in context: GraphicsContext) {
        guard !pose.isSitting else {
            context.tube(.curve([(side * 20, -20), (side * 40, -14), (side * 46, 8)]), 20, Paint.pig, edge: 23.5)
            context.paint(.oval(side * 48, 12, 26, 17), Paint.hoof)
            return
        }
        let phase = pose.stride.map { $0 + (side > 0 ? 0 : .pi) }
        let foot = side * 21 + 13 * (phase.map { sin($0) } ?? 0)
        let lift = 9 * max(0, phase.map { cos($0) } ?? 0)
        context.tube(.line([(side * 19, -30), (foot, -12 - lift)]), 20, Paint.pig, edge: 23.5)
        context.paint(.box(foot - 12, -13 - lift, 24, 13, round: 5), Paint.hoof)
    }

    private static func head(_ pose: Pose, in context: GraphicsContext) {
        var head = context
        head.translateBy(x: 0, y: -132)
        head.rotate(by: .radians(pose.gaze.x * 0.05))
        let turn = pose.gaze.x * 9
        let earLift: CGFloat = pose.eyes == .wide ? 5 : 0
        for side in [-1.0, 1] {
            head.paint(
                .blob([(side * 20, -34), (side * 46, -56 - earLift), (side * 54, -32 - earLift), (side * 40, -12)]),
                Paint.pig, outline: 1.8)
            head.fill(
                .blob([(side * 28, -34), (side * 44, -47 - earLift), (side * 48, -32 - earLift), (side * 39, -20)]),
                with: .color(Paint.hoof))
        }
        head.paint(.oval(0, 0, 106, 88), Paint.pig, outline: 1.8)
        for side in [-1.0, 1] {
            head.fill(.circle(side * 38 + turn * 0.6, 12, 9), with: .color(Color(hex: 0xEE7088).opacity(0.65)))
            eye(at: side * 22 + turn, pose, in: head)
        }
        // The snout sticks out, so it turns farther than the eyes.
        let snout = turn * 1.3
        mouth(pose.mouth, at: snout, in: head)
        head.paint(.oval(snout, 8, 44, 30), Paint.pig.darker(0.07), outline: 1.7)
        for side in [-1.0, 1] { head.fill(.oval(snout + side * 8, 8, 7, 12), with: .color(Paint.hoof.darker(0.3))) }
        head.picture(at: CGPoint(x: -34, y: -42), size: 40, angle: -0.5) {
            CharmArt.draw(.clover, variant: 0, isLit: false, in: $0)
        }
        guard pose.foam > 0 else { return }
        let hat: [Foam.Bubble] = [(-20, -42, 13), (-4, -48, 16), (14, -46, 14), (26, -38, 10), (6, -60, 11)].map {
            Foam.Bubble(x: $0, y: $1, radius: $2 * pose.foam)
        }
        Foam.draw(hat, in: head)
    }

    private static func eye(at x: CGFloat, _ pose: Pose, in head: GraphicsContext) {
        guard pose.eyes != .happy else {
            head.ink(.curve([(x - 9, -7), (x, -17), (x + 9, -7)]), 3.6)
            return
        }
        let isWide = pose.eyes == .wide
        let white = Path.circle(x, -13, isWide ? 13 : 9.5)
        head.fill(white, with: .color(.white))
        head.ink(white, 1.6)
        let pupil = CGPoint(x: x + pose.gaze.x * 4, y: -13 + pose.gaze.y * 5)
        head.fill(.circle(pupil.x, pupil.y, isWide ? 5 : 5.8), with: .color(Paint.ink))
        head.fill(.circle(pupil.x - 2, pupil.y - 2, 1.8), with: .color(.white))
    }

    private static func mouth(_ mouth: Mouth, at x: CGFloat, in head: GraphicsContext) {
        switch mouth {
        case .smile: head.smile(x, 25, width: 28, depth: 8, line: 2.6)
        case .grin:
            head.paint(
                .blob([(x - 19, 23), (x, 27), (x + 21, 20), (x + 12, 35), (x - 8, 36)]), Paint.snow, outline: 1.8)
        case .laugh:
            head.paint(
                .blob([(x - 19, 22), (x, 25), (x + 19, 22), (x + 11, 41), (x - 11, 41)]), Paint.wine, outline: 1.8)
        case .gasp: head.paint(.oval(x, 33, 14, 17), Paint.wine, outline: 1.8)
        case .worry: head.ink(.curve([(x - 13, 31), (x - 4, 28), (x + 4, 32), (x + 13, 29)]), 2.6)
        }
    }
}
