import MerryCore
import SwiftUI

/// A digit with a face, arms and legs, a little over 200 points high. It is never mirrored, because it has to be read.
struct DigitFigure {
    enum Role {
        /// A digit that stays. It has seen many years come and go.
        case resident
        /// A digit of the old year, dusty and with a moustache.
        case old
        /// The old one on its way to a beach.
        case retired
        /// A digit of the new year, with a propeller on its cap.
        case new
    }
    enum Eyes { case open, wide, happy, squeezed }
    enum Headgear {
        /// What belongs to its role.
        case own
        case bare
        /// The old one's top hat, on whoever finds it.
        case topHat
    }
    enum Mouth { case smile, laugh, gasp, flat, effort, whistle }

    struct Pose {
        /// Where the digit stands, between its feet.
        var place = CGPoint.zero
        /// How far it leans over, with its feet where they are.
        var lean = 0.0
        /// How far the whole figure is turned around its middle, for a flight.
        var spin = 0.0
        /// 1 is its normal height, less is squashed.
        var stretch = 1.0
        /// 1 is its normal width, more is puffed up.
        var girth = 1.0
        /// -1 to 1 for left to right, and for up to down.
        var gaze = CGPoint.zero
        /// Grows while it walks.
        var stride: Double?
        /// The hands, measured from `place`. A nil hand hangs down. An arm is as long as it has to be.
        var leftHand: CGPoint?
        var rightHand: CGPoint?
        var eyes = Eyes.open
        /// -1 for sad to 1 for angry. Nil hides the brows of everybody but the old one.
        var brows: Double?
        var mouth = Mouth.smile
        /// The turns of the propeller.
        var propeller = 0.0
        var headgear = Headgear.own
        /// The left arm reaches across the front of the digit and not behind it.
        var leftArmIsInFront = false
        /// How far a new digit has cracked, from 0 to 1. The old ones are cracked anyway.
        var crack = 0.0
        /// How far the color of an old digit has run down over a new one, from 0 to 1.
        var ageing = 0.0
        /// The size of a new digit's moustache. 1 is the one of an old digit.
        var moustache = 0.0
    }

    /// Where the parts belong on a digit, in the box of `DigitLine`.
    private struct Build {
        let face: CGPoint
        let shoulders: (left: CGPoint, right: CGPoint)
        let hips: (left: CGFloat, right: CGFloat)

        init(
            _ face: (CGFloat, CGFloat), _ left: (CGFloat, CGFloat), _ right: (CGFloat, CGFloat),
            _ hips: (CGFloat, CGFloat)
        ) {
            self.face = CGPoint(x: face.0, y: face.1)
            shoulders = (CGPoint(x: left.0, y: left.1), CGPoint(x: right.0, y: right.1))
            self.hips = hips
        }
    }

    private static let builds = [
        Build((50, 2), (8, 88), (92, 88), (32, 68)), Build((50, 8), (46, 86), (62, 86), (44, 64)),
        Build((52, 2), (52, 108), (86, 62), (30, 74)), Build((50, 2), (48, 80), (88, 112), (36, 70)),
        Build((64, 14), (14, 114), (92, 114), (60, 80)), Build((56, 2), (18, 56), (90, 108), (32, 66)),
        Build((58, 14), (12, 96), (88, 112), (36, 70)), Build((48, 2), (60, 92), (72, 84), (34, 58)),
        Build((50, 0), (14, 114), (88, 114), (34, 66)), Build((48, 0), (16, 66), (88, 84), (26, 50)),
    ]

    /// How far the box of the digit is above the ground.
    private static let legs: CGFloat = 46
    private static let thickness: CGFloat = 45
    /// The color of the new digits.
    static let red = Color(hex: 0xF0384F)
    /// The color of their caps.
    static let blue = Color(hex: 0x2D8CFF)
    /// The middle of the figure, around which it spins.
    private static let middle = CGPoint(x: 0, y: -130)

    let digit: Int
    let role: Role

    private var build: Build { Self.builds[digit] }

    private static let dust = Color(hex: 0xA98F78)

    private var color: Color {
        switch role {
        case .resident: Paint.gold
        case .old, .retired: Self.dust
        case .new: Self.red
        }
    }

    /// The color of a part while the color of an old digit reaches it, `part` of the way down.
    private func color(at part: Double, _ pose: Pose) -> Color {
        pose.ageing > part ? Self.dust : color
    }

    /// A point of the digit's box, measured from the ground between the feet.
    private static func grounded(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x - DigitLine.size.width / 2, y: point.y - DigitLine.size.height - legs)
    }

    /// Where a point of the upright digit is while it leans over.
    private static func leaning(_ point: CGPoint, _ pose: Pose) -> CGPoint {
        let (x, y) = (point.x, point.y * pose.stretch)
        return CGPoint(x: x * cos(pose.lean) - y * sin(pose.lean), y: x * sin(pose.lean) + y * cos(pose.lean))
    }

    /// Where somebody else can hold on to the digit, measured from its `place`.
    func handle(_ pose: Pose) -> CGPoint { Self.leaning(Self.grounded(build.shoulders.right), pose) }

    /// Where the brim of a hat on its head is, measured from the `place` of the upright digit.
    var crown: CGPoint {
        let face = Self.grounded(build.face)
        return CGPoint(x: face.x, y: face.y - 36)
    }

    // MARK: Figure

    func draw(_ pose: Pose, in context: GraphicsContext) {
        var figure = context
        figure.translateBy(x: pose.place.x, y: pose.place.y)
        if pose.spin != 0 {
            figure.translateBy(x: Self.middle.x, y: Self.middle.y)
            figure.rotate(by: .radians(pose.spin))
            figure.translateBy(x: -Self.middle.x, y: -Self.middle.y)
        }
        for side in [-1.0, 1] { leg(side, pose, in: figure) }
        func leftArm() { arm(from: build.shoulders.left, to: pose.leftHand ?? hanging(-1), pose, in: figure) }
        if !pose.leftArmIsInFront { leftArm() }
        var body = figure
        body.rotate(by: .radians(pose.lean))
        body.scaleBy(x: (2 - pose.stretch) * pose.girth, y: pose.stretch)
        let corner = Self.grounded(.zero)
        body.translateBy(x: corner.x, y: corner.y)
        digit(pose, in: body)
        body.translateBy(x: build.face.x, y: build.face.y)
        face(pose, in: body)
        arm(from: build.shoulders.right, to: pose.rightHand ?? hanging(1), pose, in: figure)
        if pose.leftArmIsInFront { leftArm() }
    }

    private func hanging(_ side: CGFloat) -> CGPoint {
        let shoulder = Self.grounded(side < 0 ? build.shoulders.left : build.shoulders.right)
        return CGPoint(x: shoulder.x + side * 24, y: min(shoulder.y + 50, -24))
    }

    private func arm(from shoulder: CGPoint, to hand: CGPoint, _ pose: Pose, in figure: GraphicsContext) {
        let start = Self.leaning(Self.grounded(shoulder), pose)
        let length = hypot(hand.x - start.x, hand.y - start.y)
        let middle = start.mixed(with: hand, by: 0.5)
        // A short arm bends, and a long one is a taut rubber band that gets thinner.
        let bend = 14 * max(0, 1 - length / 110)
        // In between it hangs through a little.
        let sag = 15 * max(0, 1 - abs(length - 165) / 85)
        let width = max(6, 11 - length * 0.016)
        let path = Path.curve([
            (start.x, start.y), (middle.x + (hand.x < start.x ? -bend : bend), middle.y + bend + sag), (hand.x, hand.y),
        ])
        figure.tube(path, width, color(at: 0.55, pose).darker(0.12), edge: width + 3.6)
        figure.paint(.circle(hand.x, hand.y, 11), Paint.snow, outline: 1.8)
        let side: CGFloat = hand.x < start.x ? -1 : 1
        figure.paint(.circle(hand.x - side * 3, hand.y - 9, 4.6), Paint.snow, outline: 1.6)
        figure.fill(.circle(hand.x - side * 2, hand.y - 6, 4), with: .color(Paint.snow))
    }

    private func leg(_ side: CGFloat, _ pose: Pose, in figure: GraphicsContext) {
        let x = (side < 0 ? build.hips.left : build.hips.right) - DigitLine.size.width / 2
        let hip = Self.leaning(CGPoint(x: x, y: -Self.legs), pose)
        let phase = pose.stride.map { $0 + (side > 0 ? 0 : .pi) }
        let foot = CGPoint(x: x + 17 * (phase.map { sin($0) } ?? 0), y: -11 * max(0, phase.map { cos($0) } ?? 0))
        figure.tube(.line([(hip.x, hip.y), (foot.x, foot.y - 7)]), 11, color(at: 0.95, pose).darker(0.12), edge: 14.6)
        let shoe: Color =
            switch role {
            case .resident: Paint.cocoa
            case .old: Paint.iron
            case .retired: Paint.frost
            case .new: Paint.snow
            }
        figure.paint(
            .blob([
                (foot.x - 12, foot.y), (foot.x - 12, foot.y - 11), (foot.x + 1, foot.y - 14), (foot.x + 16, foot.y - 9),
                (foot.x + 18, foot.y),
            ]), shoe, outline: 1.8)
    }

    private func digit(_ pose: Pose, in body: GraphicsContext) {
        let line = DigitLine.all[digit]
        body.ink(line, Self.thickness + 5)
        stroke(line, color, in: body)
        if pose.ageing > 0 {
            var above = body
            above.clip(to: .box(-40, -40, 180, 250 * pose.ageing))
            stroke(line, Self.dust, in: above)
        }
        body.ink(line.offsetBy(dx: -8, dy: -8), 5, .white.opacity(role == .old ? 0.16 : 0.45))
        switch role {
        case .old, .retired:
            // Cracks, dust and a plaster: it was a long year.
            crack(at: 0.62, size: 1, in: body)
            plaster(at: 0.8, in: body)
        case .new:
            if let spot = line.trimmedPath(from: 0, to: 0.72).currentPoint {
                body.fill(.star(spot.x, spot.y, outer: 12, inner: 5.4), with: .color(Paint.gold))
            }
            crack(at: 0.87, size: 2.4 * pose.crack, in: body)
            if pose.ageing > 0.6 { plaster(at: 0.52, in: body) }
        case .resident: break
        }
    }

    private func stroke(_ line: Path, _ color: Color, in body: GraphicsContext) {
        body.stroke(
            line,
            with: .linearGradient(
                Gradient(colors: [color.lighter(0.3), color, color.darker(0.22)]), startPoint: CGPoint(x: 0, y: -20),
                endPoint: CGPoint(x: 100, y: 190)),
            style: StrokeStyle(lineWidth: Self.thickness, lineCap: .round, lineJoin: .round))
    }

    /// Two strips of tape at a part of the way along the line.
    private func plaster(at part: CGFloat, in body: GraphicsContext) {
        guard let spot = DigitLine.all[digit].trimmedPath(from: 0, to: part).currentPoint else { return }
        var tape = body
        tape.translateBy(x: spot.x, y: spot.y)
        for angle in [0.75, -0.75] {
            var strip = tape
            strip.rotate(by: .radians(angle))
            strip.paint(.box(-15, -5, 30, 10, round: 5), Paint.skin, outline: 1.4)
        }
    }

    /// A crack across the digit, at a part of the way along its line.
    private func crack(at part: CGFloat, size: CGFloat, in body: GraphicsContext) {
        guard size > 0, let spot = DigitLine.all[digit].trimmedPath(from: 0, to: part).currentPoint else { return }
        var inside = body
        inside.clip(
            to: DigitLine.all[digit].strokedPath(
                StrokeStyle(lineWidth: Self.thickness, lineCap: .round, lineJoin: .round)))
        inside.translateBy(x: spot.x, y: spot.y)
        inside.scaleBy(x: size, y: size)
        inside.ink(.line([(-24, -8), (-10, 1), (-6, -7), (6, 3)]), 2, Paint.ink)
        inside.ink(.line([(-10, 1), (-12, 11)]), 1.6, Paint.ink)
    }

    // MARK: Face

    /// Draws around the middle of the face.
    private func face(_ pose: Pose, in face: GraphicsContext) {
        let turn = pose.gaze.x * 5
        for side in [-1.0, 1] {
            if role == .new { face.fill(.circle(side * 23 + turn, 8, 6), with: .color(.white.opacity(0.35))) }
            eye(at: side * 14.5 + turn, side, pose, in: face)
        }
        mouth(pose, at: turn, in: face)
        switch role {
        case .resident: break
        case .new:
            if pose.headgear == .own {
                var worn = face
                worn.translateBy(x: 2, y: -21)
                worn.rotate(by: .radians(0.08))
                Self.cap(propeller: pose.propeller, in: worn)
            }
            if pose.moustache > 0 {
                var small = face
                small.translateBy(x: turn, y: 12)
                small.scaleBy(x: pose.moustache, y: pose.moustache)
                small.translateBy(x: -turn, y: -12)
                moustache(pose, at: turn, in: small)
            }
        case .old, .retired:
            moustache(pose, at: turn, in: face)
            if pose.headgear == .own { hat(in: face) }
        }
        if pose.headgear == .topHat {
            // It is too big, so it sits low.
            var head = face
            head.translateBy(x: 0, y: -14)
            head.rotate(by: .radians(0.14))
            Self.topHat(in: head)
        }
        if role == .retired { sunglasses(at: turn, in: face) }
    }

    private func eye(at x: CGFloat, _ side: CGFloat, _ pose: Pose, in face: GraphicsContext) {
        let looksOld = role == .old || pose.ageing > 0.2
        switch pose.eyes {
        case .happy: face.ink(.curve([(x - 9, -3), (x, -13), (x + 9, -3)]), 4)
        case .squeezed:
            face.ink(.line([(x - side * 8, -13), (x + side * 7.2, -6), (x - side * 8, 1)]), 4)
        case .open, .wide:
            let size: CGFloat = pose.eyes == .wide ? 15.5 : 13
            let white = Path.circle(x, -6, size)
            face.fill(white, with: .color(.white))
            face.ink(white, 2)
            let pupil = CGPoint(x: x + pose.gaze.x * 6, y: -6 + pose.gaze.y * 6)
            face.fill(.circle(pupil.x, pupil.y, pose.eyes == .wide ? 5 : 6.4), with: .color(Paint.ink))
            face.fill(.circle(pupil.x - 2, pupil.y - 2.4, 2), with: .color(.white))
            // The old one has seen it all, so its lids hang.
            if looksOld, pose.eyes == .open {
                var lid = face
                lid.clip(to: white)
                lid.fill(.box(x - 16, -22, 32, 11), with: .color(color(at: 0.2, pose).darker(0.1)))
                lid.ink(.line([(x - 16, -11), (x + 16, -11)]), 2)
            }
        }
        guard let brows = pose.brows ?? (role == .old ? 0 : nil) else { return }
        let (inner, outer) = (x - side * 10, x + side * 12)
        let line = Path.curve([(inner, -23 + brows * 6), (x, -26), (outer, -22 - brows * 5)])
        if looksOld { face.tube(line, 7, Paint.snow, edge: 10.5) } else { face.ink(line, 4.5) }
    }

    private func mouth(_ pose: Pose, at x: CGFloat, in face: GraphicsContext) {
        // The moustache hides most of the old one's mouth.
        let y: CGFloat = role == .old || role == .retired || pose.moustache > 0 ? 25 : 12
        switch pose.mouth {
        case .smile: face.smile(x, y, width: 18, depth: 6, line: 3)
        case .laugh:
            face.paint(
                .blob([(x - 12, y - 2), (x, y), (x + 12, y - 2), (x + 7, y + 10), (x - 7, y + 10)]), Paint.wine,
                outline: 2)
        case .gasp: face.paint(.oval(x, y + 3, 11, 13), Paint.wine, outline: 2)
        case .flat: face.ink(.line([(x - 8, y + 2), (x + 8, y + 2)]), 3)
        case .effort:
            face.paint(.box(x - 12, y - 3, 24, 11, round: 4), Paint.snow, outline: 2)
            for step in [-4.0, 4] { face.ink(.line([(x + step, y - 3), (x + step, y + 8)]), 1.4) }
        case .whistle: face.paint(.circle(x + 4, y + 3, 4.5), Paint.wine, outline: 2)
        }
    }

    private func moustache(_ pose: Pose, at x: CGFloat, in face: GraphicsContext) {
        let droop: CGFloat = 5 * CGFloat(max(0, -(pose.brows ?? 0))) - (pose.eyes == .happy || role == .retired ? 6 : 0)
        for side in [-1.0, 1] {
            face.paint(
                .blob([
                    (x, 9), (x + side * 13, 7), (x + side * 26, 14 + droop), (x + side * 37, 11 + droop * 1.8),
                    (x + side * 29, 25 + droop), (x + side * 12, 24),
                ]), Paint.snow, outline: 1.8)
        }
        face.paint(.oval(x, 6, 16, 13), Color(hex: 0xD98A74), outline: 1.8)
    }

    /// The propeller turns in front of the viewer, so it only gets shorter and longer.
    static func cap(propeller: Double, in cap: GraphicsContext) {
        let dome = Path.blob([(-24, 0), (-20, -17), (0, -26), (20, -17), (24, 0), (0, 3)])
        cap.paint(dome, Self.blue, outline: 0)
        var inside = cap
        inside.clip(to: dome)
        inside.fill(.blob([(-9, 4), (-8, -16), (0, -28), (8, -16), (9, 4)]), with: .color(Paint.gold))
        cap.ink(dome, 2)
        cap.tube(.line([(0, -26), (0, -34)]), 3, Paint.iron, edge: 5)
        let reach = 24 * cos(propeller)
        for side in [-1.0, 1] {
            cap.paint(
                .blob([(0, -36), (side * reach * 0.6, -41), (side * reach, -36), (side * reach * 0.6, -32)]),
                side < 0 ? Paint.pine : Paint.gold, outline: 1.6)
        }
        cap.paint(.circle(0, -36, 3.6), Paint.cranberry, outline: 1.4)
    }

    private func hat(in face: GraphicsContext) {
        var hat = face
        hat.translateBy(x: 0, y: -24)
        hat.rotate(by: .radians(-0.1))
        if role == .retired {
            let straw = Color(hex: 0xF3D58A)
            hat.paint(.oval(0, -2, 88, 18), straw, outline: 2)
            hat.paint(.blob([(-23, -4), (-20, -24), (0, -30), (20, -24), (23, -4), (0, 0)]), straw, outline: 2)
            hat.tube(.curve([(-22, -8), (0, -4), (22, -8)]), 6, Paint.cranberry, edge: 9)
            return
        }
        Self.topHat(in: hat)
    }

    /// Its brim is at zero.
    static func topHat(in hat: GraphicsContext) {
        let felt = Color(hex: 0x4B4550)
        hat.paint(.oval(0, -3, 72, 13), felt, outline: 2)
        // A dent, because the year sat on it more than once.
        hat.paint(
            .polygon([(-23, -5), (-26, -48), (-8, -51), (2, -45), (14, -51), (25, -47), (22, -5)]), felt, outline: 2)
        hat.fill(.polygon([(-23, -6), (-23.6, -17), (22.8, -17), (22, -6)]), with: .color(Paint.wine))
    }

    private func sunglasses(at x: CGFloat, in face: GraphicsContext) {
        face.ink(.line([(x - 30, -9), (x + 30, -9)]), 4)
        for side in [-1.0, 1] {
            let glass = Path.blob([
                (x + side * 3, -14), (x + side * 27, -15), (x + side * 26, 0), (x + side * 15, 5), (x + side * 5, 0),
            ])
            face.paint(glass, Paint.iron, outline: 2)
            face.gloss(.line([(x + side * 15 - 6, -3), (x + side * 15 + 2, -12), (x + side * 15 + 6, -12)]), 0.55)
        }
    }

    // MARK: Suitcase

    /// The suitcase hangs from its handle, which is at zero. `lid` is how far it is open, from 0 to 1.
    static func suitcase(lid: Double, in context: GraphicsContext) {
        if lid > 0 {
            context.paint(.box(-38, 8 - 46 * lid, 76, 46 * lid + 4, round: 7), Paint.crust, outline: 2)
            context.fill(.box(-32, 13 - 46 * lid, 64, 40 * lid, round: 5), with: .color(Paint.cranberry))
        }
        context.tube(.curve([(-13, 8), (-10, -1), (10, -1), (13, 8)]), 4.5, Paint.cocoa, edge: 7.5)
        context.paint(.box(-40, 7, 80, 54, round: 8), Paint.cookie, outline: 2)
        for x in [-30.0, 22] { context.paint(.box(x, 7, 8, 54), Paint.crust, outline: 1.4) }
        for (x, y) in [(-40.0, 7.0), (28, 7), (-40, 49), (28, 49)] {
            context.paint(.box(x, y, 12, 12, round: 4), Paint.gold, outline: 1.3)
        }
        // A picture of a beach with a palm tree.
        let picture = Path.circle(0, 35, 18)
        var beach = context
        beach.clip(to: picture)
        beach.fill(picture, with: .color(Paint.ice))
        beach.fill(.circle(9, 26, 5), with: .color(Paint.carrot))
        beach.fill(.oval(-2, 53, 44, 18), with: .color(Paint.warm))
        beach.ink(.curve([(-2, 47), (-1, 38), (-5, 30)]), 3, Paint.crust)
        for (x, y) in [(-16.0, 32.0), (-13, 23), (2, 23), (7, 32)] {
            beach.ink(.curve([(-5, 29), ((x - 5) / 2, y - 3), (x, y + 3)]), 3.2, Paint.pine)
        }
        context.ink(picture, 1.8, Paint.snow)
    }
}
