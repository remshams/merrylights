import SwiftUI

/// A tiger rug that is more awake than it should be. It is made of felt, so no tiger was harmed.
enum TigerRug {
    enum Eyes { case dozing, wide, crossed, annoyed, wink, happy }

    struct Pose {
        var eyes = Eyes.dozing
        var gaze = CGPoint.zero
        var headLift: CGFloat = 0
        /// Radians the head turns. Below 0, the mouth goes to the right.
        var nod = 0.0
        /// Above 0, something presses on its head. Below 0, the head springs back.
        var squash = 0.0
        /// 0 lies flat, 1 stands straight up.
        var tail = 0.0
        /// How far the hide lifts while the rug crawls.
        var crawl = 0.0
        var tipsy = 0.0
        var tongue = 0.0
        /// How far its mouth is open.
        var mouth = 0.0
        var time = 0.0
        /// 0 lies flat. At 1 it stands on its hind paws, still as flat as a rug. The head comes off the floor first.
        var rise = 0.0

        /// How far the hide lifts at `x`. The wave runs from the head to the tail.
        fileprivate func wave(_ x: CGFloat) -> CGFloat { crawl * 16 * max(0, sin(x / 45 + time * 11)) }

        /// Where a point of the flat hide is while the rug peels off the floor.
        fileprivate func peeled(_ x: CGFloat, _ y: CGFloat) -> (CGFloat, CGFloat) {
            guard rise > 0, x > TigerRug.heel else { return (x, y) }
            let steps = 24
            let step = (x - TigerRug.heel) / CGFloat(steps)
            var spine = CGPoint(x: TigerRug.heel, y: TigerRug.spine)
            var turn = 0.0
            for index in 0..<steps {
                let way = (Double(index) + 0.5) * step / (TigerRug.headX - TigerRug.heel)
                turn = .pi / 2 * StageSet.ease(0.75 * (1 - way), 0.75 * (1 - way) + 0.25, at: rise)
                spine.x += step * cos(turn)
                spine.y -= step * sin(turn)
            }
            return (spine.x + (y - TigerRug.spine) * sin(turn), spine.y + (y - TigerRug.spine) * cos(turn))
        }
    }

    /// Where the hide leaves the floor when the rug gets up, and how high its middle is.
    static let heel: CGFloat = -150
    private static let spine: CGFloat = -27

    /// The head from the middle of the hide.
    static let headX: CGFloat = 150
    /// Where a raised tail ends.
    static let tailTop = CGPoint(x: -190, y: -210)

    static let orange = Color(hex: 0xF2922E)
    static let cream = Color(hex: 0xFFF1D6)

    /// The hide lies around the origin on the ground, with the head at the right end.
    static func draw(_ pose: Pose, in context: GraphicsContext) {
        tail(pose, context)
        hide(pose, context)
        drawHead(pose, in: context)
    }

    /// Only the head, where `draw` has it. It goes over somebody who lies on the rug.
    static func drawHead(_ pose: Pose, in context: GraphicsContext) {
        var head = context
        let (x, y) = pose.peeled(headX, -44)
        head.translateBy(x: x, y: y - pose.headLift)
        head.rotate(by: .radians(pose.nod))
        head.scaleBy(x: 1 + 0.18 * pose.squash, y: 1 - 0.22 * pose.squash)
        self.head(pose, head)
    }

    private static func tail(_ pose: Pose, _ context: GraphicsContext) {
        let flat = [(-140, -28), (-200, -36), (-240, -22), (-285, -34)].map { CGPoint(x: $0.0, y: $0.1) }
        let raised = [CGPoint(x: -140, y: -28), CGPoint(x: -215, y: -50), CGPoint(x: -205, y: -130), tailTop]
        let points = zip(flat, raised).map { $0.mixed(with: $1, by: pose.tail) }
        let path = Path.curve(points.map { ($0.x, $0.y) })
        context.tube(path, 16, orange, edge: 20)
        context.stroke(
            path, with: .color(Paint.ink), style: StrokeStyle(lineWidth: 16, dash: [7, 19], dashPhase: 4))
        context.ball(points[3].x, points[3].y, 11, Paint.ink)
    }

    private static func hide(_ pose: Pose, _ context: GraphicsContext) {
        let outline: [(CGFloat, CGFloat)] = [
            (-146, -28), (-164, -42), (-200, -54), (-208, -68), (-186, -76), (-134, -56), (-60, -50), (40, -50),
            (78, -58), (112, -80), (138, -84), (144, -70), (122, -50), (140, -30), (124, -12), (152, 2), (152, 15),
            (124, 17), (78, 0), (20, -5), (-60, -5), (-130, 0), (-184, 15), (-214, 14), (-212, 1), (-166, -14),
        ]
        let hide = Path.blob(outline.map { pose.peeled($0.0, $0.1 - pose.wave($0.0)) })
        scallops(hide, context)
        context.paint(hide, orange, outline: 0)
        var inside = context
        inside.clip(to: hide)
        inside.ink(hide, 9, cream)
        for (index, x) in stride(from: -132.0, through: 112, by: 25).enumerated() {
            let lift = pose.wave(x)
            let tip = x + (index.isMultiple(of: 2) ? 7 : -3)
            let upper = [(x - 7, -64.0), (x + 7, -64), (x + 5, -40), (tip, -31), (x - 2, -40)]
            let lower = [(x + 4, 8.0), (x + 18, 8), (x + 11, -12), (x + 8, -21), (x + 3, -11)]
            for stripe in [upper, lower] {
                inside.fill(.blob(stripe.map { pose.peeled($0.0, $0.1 - lift) }), with: .color(Paint.ink))
            }
        }
        for (x, y) in [(-184.0, -64.0), (118, -70), (-186, 6), (126, 8)] {
            inside.ink(.line([pose.peeled(x - 5, y - 14), pose.peeled(x + 3, y + 14)]), 5)
        }
        context.ink(hide, 1.6)
        // Claws
        for (x, y, side) in [(-207.0, -66.0, -1.0), (141, -78, 1), (-213, 8, -1), (152, 9, 1)] {
            for toe in [-5.0, 0, 5] {
                let height = y + toe - pose.wave(x)
                context.ink(.line([pose.peeled(x - side, height), pose.peeled(x + side * 6, height)]), 1.8)
            }
        }
    }

    /// The scalloped edge says rug, and not a tiger that takes a nap.
    static func scallops(_ hide: Path, _ context: GraphicsContext) {
        for (width, color) in [(19.0, Paint.ink), (15.5, Paint.cranberry)] {
            context.stroke(
                hide, with: .color(color),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: [0.1, 12.5]))
            context.ink(hide, width - 6, color)
        }
    }

    // MARK: Head

    /// The head around the origin, about 100 wide.
    static func head(_ pose: Pose, _ context: GraphicsContext) {
        for side in [-1.0, 1] {
            context.paint(.circle(side * 36, -36, 15), orange, outline: 1.8)
            context.fill(.circle(side * 36, -35, 8), with: .color(cream))
        }
        let face = Path.blob([
            (0, -48), (-34, -40), (-52, -10), (-48, 20), (-24, 38), (0, 41), (24, 38), (48, 20), (52, -10), (34, -40),
        ])
        context.paint(face, orange, outline: 0)
        var inside = context
        inside.clip(to: face)
        for side in [-1.0, 1] {
            for (y, length) in [(-14.0, 17.0), (2, 20), (17, 15)] {
                inside.fill(
                    .polygon([(side * 56, y - 5), (side * (52 - length), y + 1), (side * 56, y + 6)]),
                    with: .color(Paint.ink))
            }
            inside.fill(.polygon([(side * 8, -52), (side * 18, -52), (side * 9, -30)]), with: .color(Paint.ink))
        }
        inside.fill(.polygon([(-4, -52), (4, -52), (0, -24)]), with: .color(Paint.ink))
        context.ink(face, 1.8)
        for side in [-1.0, 1] {
            context.fill(.oval(side * 20, -10, 28, 27), with: .color(cream))
            context.fill(.circle(side * 34, 13, 9), with: .color(Paint.cranberry.opacity(0.45 * pose.tipsy)))
            eye(pose, side: side, context)
        }
        muzzle(pose, context)
    }

    private static func eye(_ pose: Pose, side: CGFloat, _ context: GraphicsContext) {
        let x = side * 20
        switch pose.eyes {
        case .dozing: context.ink(.curve([(x - 10, -10), (x, -4), (x + 10, -10)]), 3.2)
        case .happy: context.ink(.curve([(x - 10, -5), (x, -15), (x + 10, -5)]), 3.4)
        case .wink where side > 0: context.ink(.curve([(x - 10, -9), (x, -4), (x + 10, -11)]), 3.6)
        case .wide, .crossed, .annoyed, .wink:
            context.fill(.circle(x, -10, 11), with: .color(.white))
            context.ink(.circle(x, -10, 11), 1.6)
            let gaze = pose.eyes == .crossed ? CGPoint(x: -side, y: -0.7) : pose.gaze
            context.fill(.circle(x + gaze.x * 5, -10 + gaze.y * 5, 5.4), with: .color(Paint.ink))
            context.fill(.circle(x + gaze.x * 5 - 1.8, -12 + gaze.y * 5, 1.7), with: .color(.white))
            guard pose.eyes == .annoyed else { return }
            let (inner, outer) = (x - side * 13, x + side * 13)
            context.fill(
                .polygon([(inner, -26), (outer, -26), (outer, -18), (inner, -9)]), with: .color(orange))
            context.ink(.line([(inner, -9), (outer, -18)]), 3)
        }
    }

    private static func muzzle(_ pose: Pose, _ context: GraphicsContext) {
        if pose.mouth > 0 {
            context.paint(.oval(0, 27 + 6 * pose.mouth, 26, 10 + 18 * pose.mouth), Paint.wine, outline: 1.6)
        }
        if pose.tongue > 0 {
            context.paint(.box(-7, 28, 14, 14 * pose.tongue + 4, round: 6), Paint.blush, outline: 1.4)
        }
        for side in [-1.0, 1] {
            context.paint(.oval(side * 11, 19, 25, 20), cream, outline: 1.5)
            let tooth = Path.polygon([(side * 13 - 3.5, 28), (side * 13 + 3.5, 28), (side * 13, 36)])
            context.fill(tooth, with: .color(.white))
            context.ink(tooth, 1.2)
            for y in [16.0, 21] {
                context.ink(.line([(side * 18, y + 1), (side * 60, y * 3 - 37)]), 1, .white)
            }
        }
        context.paint(.blob([(-9, 5), (9, 5), (4, 13), (0, 15), (-4, 13)]), Paint.pig, outline: 1.4)
    }
}
