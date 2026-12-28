import MerryCore
import SwiftUI

/// A clock tower with a bell on top and a front door. Its walls are soft, because things get stuck in it.
enum BellClock {
    struct Pose {
        /// How many strokes the dial has counted. The newest one is still lighting up between two numbers.
        var strokes = 0.0
        /// How far the minute hand is from midnight, in radians.
        var hands = 0.0
        /// How far the bell swings, in radians.
        var swing = 0.0
        /// How far the bell is thrown up.
        var toss: CGFloat = 0
        /// How far something inside presses the walls out, and at which height above the ground.
        var bulge: CGFloat = 0
        var bulgeHeight: CGFloat = 0
        /// 0 is closed, 1 is wide open.
        var door = 0.0
        var lean = 0.0
        /// 1 is its normal height, less is squashed.
        var stretch = 1.0

        /// How much of the bulge there is at a height above the ground.
        func bulge(at height: CGFloat) -> CGFloat {
            let way = abs(height - bulgeHeight) / 78
            // The cornice holds the walls together.
            return bulge * exp(-way * way * way) * (1 - StageSet.ease(290, 356, at: height))
        }
    }

    static let doorWidth: CGFloat = 148
    /// The floor behind the door.
    static let step: CGFloat = 12
    static let roof: CGFloat = 500
    static let bell = CGPoint(x: 0, y: -398)
    /// Where something bounces off the bell.
    static let rim = CGPoint(x: 32, y: -393)

    private static let doorHeight: CGFloat = 196
    private static let dialHeight: CGFloat = 272
    private static let eaves: CGFloat = 352
    private static let wall = Color(hex: 0xB5303F)
    private static let stone = Color(hex: 0xF3DDB0)
    static let dark = Color(hex: 0x3A1620)

    /// The hole in the wall, around the foot of the clock.
    static let doorway = Path { path in
        let half = doorWidth / 2
        let arch = -doorHeight + half * 0.8
        path.move(to: CGPoint(x: -half, y: -step))
        path.addLine(to: CGPoint(x: -half, y: arch))
        path.addCurve(
            to: CGPoint(x: half, y: arch), control1: CGPoint(x: -half, y: -doorHeight - 14),
            control2: CGPoint(x: half, y: -doorHeight - 14))
        path.addLine(to: CGPoint(x: half, y: -step))
        path.closeSubpath()
    }

    /// `context` at the foot of the clock, bent like the clock.
    static func frame(_ pose: Pose, _ context: GraphicsContext) -> GraphicsContext {
        var frame = context
        frame.rotate(by: .radians(pose.lean))
        frame.scaleBy(x: 2 - pose.stretch, y: pose.stretch)
        return frame
    }

    /// Everything but the door, with an open doorway. In a mirrored context, `isMirrored` keeps the numbers readable.
    static func draw(_ pose: Pose, isMirrored: Bool, in context: GraphicsContext) {
        belfry(pose, context)
        let body = walls(pose)
        context.paint(body, wall, outline: 0)
        var front = context
        front.clip(to: body)
        bricks(front)
        context.ink(body, 2)
        context.paint(.box(-140, -26, 280, 26, round: 5), stone, outline: 1.8)
        context.paint(.box(-138, -eaves - 8, 276, 20, round: 6), Paint.gold, outline: 1.8)
        context.tube(doorway, 17, stone, edge: 21)
        context.fill(doorway, with: .color(dark))
        context.ink(doorway, 1.8)
        dial(pose, isMirrored: isMirrored, context)
    }

    private static func walls(_ pose: Pose) -> Path {
        let heights = stride(from: CGFloat(0), through: eaves, by: 8)
        func side(_ height: CGFloat) -> CGFloat { 124 + pose.bulge(at: height) }
        return .polygon(heights.map { (-side($0), -$0) } + heights.reversed().map { (side($0), -$0) })
    }

    private static func bricks(_ context: GraphicsContext) {
        for row in 0..<17 {
            let y = -44 - CGFloat(row) * 20
            for column in 0..<8 where scatter(row * 8 + column, 301) < 0.3 {
                let x = -170 + CGFloat(column) * 46 + (row.isMultiple(of: 2) ? 0 : 23)
                let brick = Path.box(x, y, 36, 13, round: 3)
                context.fill(brick, with: .color(wall.lighter(0.16)))
                context.ink(brick, 1, wall.darker(0.35))
            }
        }
    }

    // MARK: Belfry

    private static func belfry(_ pose: Pose, _ context: GraphicsContext) {
        context.fill(.box(-60, -460, 120, 110), with: .color(dark))
        var bell = context
        bell.translateBy(x: 0, y: -448 - pose.toss)
        bell.rotate(by: .radians(pose.swing))
        // The clapper lags behind.
        let clapper = -pose.swing * 26
        bell.tube(.line([(0, 20), (clapper, 70)]), 4, Paint.iron, edge: 7)
        bell.ball(clapper, 72, 9, Paint.iron)
        bell.paint(
            .blob([
                (-7, 0), (-22, 8), (-27, 34), (-41, 58), (-38, 64), (0, 67), (38, 64), (41, 58), (27, 34), (22, 8),
                (7, 0),
            ]), Paint.gold, outline: 2)
        bell.ink(.curve([(-30, 48), (0, 53), (30, 48)]), 1.6, Paint.amber.darker(0.2))
        bell.gloss(.blob([(-17, 14), (-12, 13), (-16, 44), (-24, 48)]), 0.6)
        bell.paint(.box(-9, -8, 18, 11, round: 4), Paint.amber, outline: 1.6)
        for side in [-1.0, 1] {
            context.paint(.box(side * 68 - 11, -462, 22, 112, round: 3), wall.lighter(0.12), outline: 1.8)
        }
        context.paint(
            .blob([
                (-100, -452), (-84, -466), (-52, -484), (0, -roof), (52, -484), (84, -466), (100, -452), (0, -450),
            ]), Color(hex: 0x47506B), outline: 2)
        context.ball(0, -roof - 5, 8, Paint.gold)
    }

    // MARK: Dial

    private static func dial(_ pose: Pose, isMirrored: Bool, _ context: GraphicsContext) {
        var dial = context
        dial.translateBy(x: 0, y: -dialHeight)
        let swell = 1 + pose.bulge(at: dialHeight) / 220
        dial.scaleBy(x: swell * (isMirrored ? -1 : 1), y: swell)
        dial.paint(.circle(0, 0, 72), Paint.gold, outline: 2)
        dial.paint(.circle(0, 0, 63), Color(hex: 0xFFF8E6), outline: 1.6)
        for hour in 1...12 {
            let angle = Double(hour) / 12 * 2 * .pi
            let spot = CGPoint(x: sin(angle) * 49, y: -cos(angle) * 49)
            // The number of each stroke stays lit.
            let lit = StageSet.progress(Double(hour - 1), Double(hour), at: pose.strokes)
            dial.fill(.circle(spot.x, spot.y, 12 * lit), with: .color(Paint.cranberry))
            dial.draw(
                Text(verbatim: "\(hour)").font(.system(size: 15, weight: .bold, design: .serif))
                    .foregroundStyle(lit > 0.5 ? .white : Paint.ink), at: spot)
        }
        for (length, width, turn) in [(24.0, 6.0, pose.hands / 12), (37, 4, pose.hands)] {
            dial.ink(.line([(0, 0), (sin(turn) * length, -cos(turn) * length)]), width)
        }
        dial.ball(0, 0, 5, Paint.gold)
    }

    // MARK: Door

    /// The door swings out to the left.
    static func door(_ pose: Pose, in context: GraphicsContext) {
        let width = cos(pose.door * 2)
        guard abs(width) > 0.02 else { return }
        let isFront = width > 0
        var leaf = context
        leaf.translateBy(x: -doorWidth / 2, y: 0)
        leaf.scaleBy(x: width, y: 1)
        leaf.translateBy(x: doorWidth / 2, y: 0)
        leaf.paint(doorway, Color(hex: isFront ? 0x2B7A78 : 0x1D5755), outline: 2)
        var planks = leaf
        planks.clip(to: doorway)
        for x in [-37.0, 0, 37] { planks.ink(.line([(x, 0), (x, -doorHeight)]), 1.6, Paint.ink.opacity(0.6)) }
        guard isFront else { return }
        for y in [-136.0, -51] { leaf.paint(.box(-doorWidth / 2, y, 66, 12, round: 5), Paint.gold, outline: 1.4) }
        leaf.ball(52, -88, 7, Paint.gold)
    }
}
