import MerryCore
import SwiftUI

/// Penguin sled race: penguins belly-slide along the bottom, overtake each other, and the last one trips on
/// a bump, rolls head over heels, lands dizzy and waddles after the others.
enum PenguinRaceShow: SurpriseShow {
    static let stills = [(name: "penguin-race", time: 3.0), (name: "penguin-race-2", time: 4.3)]

    static func emblem(_ box: GraphicsContext) {
        box.fill(.oval(32, 57, 62, 8), with: .color(Paint.shade))
        var penguin = box
        penguin.translateBy(x: 27, y: 53)
        penguin.scaleBy(x: 0.52, y: 0.52)
        slider(scarf: Paint.cranberry, phase: 0.9, in: penguin)
        for (x, y, radius) in [(5.0, 53.0, 4.0), (-2, 49, 3), (-6, 55, 2.5)] {
            box.fill(.circle(x, y, radius), with: .color(.white))
            box.ink(.circle(x, y, radius), 0.8, Paint.shade)
        }
    }

    /// A racer who keeps sliding to the end. `surge` pulls it ahead early and back later, or the other way round, so
    /// the two cross in the middle.
    private struct Racer {
        let lane: Int
        let scarf: Color
        let start: Double
        let finish: Double
        let surge: Double
    }

    private static let leaders = [
        Racer(lane: 0, scarf: Paint.cranberry, start: 0.3, finish: 7.6, surge: 0.09),
        Racer(lane: 1, scarf: Color(hex: 0x2D6BD8), start: 0.5, finish: 7.0, surge: -0.09),
    ]
    private static let trailerScarf = Paint.pine.lighter(0.1)

    private static let trailerStart = 0.9
    private static let trips = 3.6
    private static let lands = 4.9
    private static let waddles = 6.4
    private static let leaves = 10.3

    /// How far the penguins start and stop outside the screen.
    private static let margin: CGFloat = 150
    private static let fallDistance: CGFloat = 230
    /// How high the middle of an upright penguin is above the snow.
    private static let standHeight: CGFloat = 52

    /// `rise` is the height above the bottom edge.
    private typealias Lane = (rise: CGFloat, scale: CGFloat)

    /// Back to front, so the front lane covers the ones behind.
    private static let lanes: [Lane] = [(116, 1.3), (82, 1.4), (48, 1.5)]
    /// The lane of the last penguin, which trips over the bump.
    private static let frontLane = lanes[2]

    private static func bumpX(_ set: StageSet) -> CGFloat { set.size.width * 0.42 }

    private static func leaderX(_ racer: Racer, at time: Double, _ set: StageSet) -> CGFloat {
        let progress = StageSet.progress(racer.start, racer.finish, at: time)
        let travel = set.size.width + margin * 2
        return -margin + travel * (progress + racer.surge * sin(2 * .pi * progress))
    }

    private static func trailerX(at time: Double, _ set: StageSet) -> CGFloat {
        if time < trips { return -margin + (bumpX(set) + margin) * StageSet.progress(trailerStart, trips, at: time) }
        if time < lands {
            let fall = StageSet.progress(trips, lands, at: time)
            return bumpX(set) + fallDistance * (1 - pow(1 - fall, 2))
        }
        let walk = StageSet.progress(waddles, leaves, at: time)
        return bumpX(set) + fallDistance + (set.size.width + margin - bumpX(set) - fallDistance) * walk
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let stage = set.mirrored(context)
        flag(set, stage)
        bump(set, stage)
        for racer in leaders {
            let lane = lanes[racer.lane]
            spray(lane: lane, set, stage, salt: 410 + racer.lane * 20) { time in
                time > racer.start && time < racer.finish ? leaderX(racer, at: time, set) : nil
            }
            var penguin = stage
            let phase = set.time * 9 + Double(racer.lane)
            penguin.translateBy(x: leaderX(racer, at: set.time, set), y: set.ground - lane.rise + sin(phase) * 1.2)
            penguin.scaleBy(x: lane.scale, y: lane.scale)
            penguin.rotate(by: .radians(sin(phase * 0.5) * 0.025))
            slider(scarf: racer.scarf, phase: set.time * 7 + Double(racer.lane) * 2, in: penguin)
        }
        let lane = frontLane
        spray(lane: lane, set, stage, salt: 450) { time in
            time > trailerStart && time < trips ? trailerX(at: time, set) : nil
        }
        trailer(set, stage)
    }

    // MARK: Finish line and bump

    private static func flag(_ set: StageSet, _ context: GraphicsContext) {
        var flag = context
        flag.opacity *= set.fade(0.6)
        let size = lanes[0].scale
        flag.translateBy(x: set.size.width - 80, y: set.ground - lanes[0].rise - 8)
        flag.scaleBy(x: size, y: size)
        flag.tube(.line([(0, 0), (0, -92)]), 2.4, Paint.warm, edge: 5)
        flag.ball(0, -94, 4.5, Paint.gold, outline: 1.2)
        let cell: CGFloat = 11
        for column in 0..<4 {
            let wave = sin(set.time * 6 + Double(column) * 0.9) * 2.4
            for row in 0..<3 {
                let isDark = (column + row).isMultiple(of: 2)
                let rect = Path.box(2 + CGFloat(column) * cell, -88 + CGFloat(row) * cell + wave, cell, cell)
                flag.fill(rect, with: .color(isDark ? Paint.ink : .white))
            }
        }
        flag.ink(.box(2, -88, cell * 4, cell * 3), 1.4)
    }

    /// The bump that trips the last penguin. It sits in the front lane.
    private static func bump(_ set: StageSet, _ context: GraphicsContext) {
        var bump = context
        bump.opacity *= set.fade(0.5)
        let size = frontLane.scale
        bump.translateBy(x: bumpX(set), y: set.ground - frontLane.rise)
        bump.scaleBy(x: size, y: size)
        bump.paint(.blob([(-52, 4), (-30, -24), (4, -32), (36, -22), (56, 4)]), Paint.ice)
        bump.ink(.curve([(-20, -14), (-8, -22), (10, -20)]), 2, Paint.frost)
        guard set.time > trips, set.time < trips + 0.9 else { return }
        let age = set.time - trips
        for index in 0..<16 {
            let angle = -.pi * (0.15 + 0.7 * scatter(index, 470))
            let speed = 140 + scatter(index, 471) * 260
            let point = CGPoint(
                x: cos(angle) * speed * age * 0.8, y: -10 + sin(angle) * speed * age + age * age * 420)
            let radius = 5 + scatter(index, 472) * 7
            bump.fill(.circle(point.x, point.y, radius), with: .color(.white.opacity(1 - age / 0.9)))
        }
    }

    /// Snow flies up behind a sliding penguin. `position` says where it was and nil when it didn't slide.
    private static func spray(
        lane: Lane, _ set: StageSet, _ context: GraphicsContext, salt: Int,
        position: (Double) -> CGFloat?
    ) {
        let rate = 14.0
        let life = 0.9
        for (puff, born, age) in set.emissions(rate: rate, life: life) {
            guard let x = position(born) else { continue }
            let fade = 1 - age / life
            let lift = (18 + scatter(puff, salt) * 22) * lane.scale
            let center = CGPoint(
                x: x - (62 + age * 90) * lane.scale,
                y: set.ground - lane.rise - 10 * lane.scale - lift * sin(age / life * .pi * 0.9))
            let radius = (5 + age * 14 + scatter(puff, salt + 1) * 4) * lane.scale
            context.fill(.circle(center.x, center.y, radius), with: .color(Paint.shade.opacity(0.9 * fade)))
            context.fill(
                .circle(center.x - radius * 0.2, center.y - radius * 0.25, radius * 0.75),
                with: .color(.white.opacity(0.95 * fade)))
        }
    }

    // MARK: The last penguin

    private static func trailer(_ set: StageSet, _ context: GraphicsContext) {
        let lane = frontLane
        let time = set.time
        guard time < leaves + 0.6 else { return }
        let x = trailerX(at: time, set)
        let ground = set.ground - lane.rise
        var penguin = context
        if time < trips {
            penguin.translateBy(x: x, y: ground + sin(time * 9) * 1.2)
            penguin.scaleBy(x: lane.scale, y: lane.scale)
            slider(scarf: trailerScarf, phase: time * 7 + 4, in: penguin)
        } else if time < lands {
            // Rolls head over heels around the middle of the body.
            let fall = StageSet.progress(trips, lands, at: time)
            let hop = sin(fall * .pi) * 150
            let height = standHeight - (1 - fall) * 30
            // The roll starts with the beak where the slider's beak was, and the body settles into the roll.
            let carried = 1 - set.ease(trips, trips + 0.25)
            let sliderBeak = CGPoint(x: 70, y: -27)
            let rolledBeak = CGPoint(x: 40, y: 24)
            let offset = CGPoint(
                x: sliderBeak.x - rolledBeak.x, y: sliderBeak.y - rolledBeak.y + height)
            penguin.translateBy(
                x: x + offset.x * lane.scale * carried,
                y: ground - height * lane.scale - hop + offset.y * lane.scale * carried)
            penguin.rotate(by: .radians(.pi / 2 + fall * 3.5 * .pi))
            penguin.scaleBy(x: lane.scale, y: lane.scale)
            standing(scarf: trailerScarf, pose: Pose(flap: sin(time * 22) * 14), in: penguin)
        } else {
            let landed = time - lands
            let squash = exp(-landed * 5) * sin(landed * 18) * 0.12
            let isShaking = time < waddles
            let walk = time * 11
            penguin.translateBy(x: x, y: ground - (isShaking ? 0 : abs(sin(walk)) * 5))
            penguin.scaleBy(x: lane.scale * (1 + squash), y: lane.scale * (1 - squash))
            penguin.rotate(by: .radians(isShaking ? 0 : sin(walk) * 0.1))
            penguin.translateBy(x: 0, y: -standHeight)
            let fadeOut = 1 - StageSet.progress(leaves, leaves + 0.6, at: time)
            penguin.opacity *= fadeOut
            let shake = isShaking ? sin(time * 17) * 0.38 * exp(-(time - lands) / 1.2) : 0
            let pose = Pose(
                flap: isShaking ? 6 : sin(walk) * 12, headTilt: shake, isDizzy: isShaking && time - lands < 1.2,
                isSitting: isShaking, step: isShaking ? 0 : sin(walk))
            standing(scarf: trailerScarf, pose: pose, in: penguin)
            if pose.isDizzy {
                dizzyStars(over: CGPoint(x: x, y: ground - (standHeight + 78) * lane.scale), set, context)
            }
        }
    }

    private static func dizzyStars(over point: CGPoint, _ set: StageSet, _ context: GraphicsContext) {
        let age = set.time - lands
        for index in 0..<4 {
            let angle = set.time * 5 + Double(index) * .pi / 2
            let center = CGPoint(x: point.x + cos(angle) * 40, y: point.y + sin(angle) * 10)
            context.fill(
                .star(center.x, center.y, outer: 7, inner: 2.8), with: .color(Paint.gold.opacity(1 - age / 1.2)))
        }
    }

    // MARK: Drawing

    private struct Pose {
        /// How far the flippers swing.
        var flap: Double = 0
        var headTilt: Double = 0
        var isDizzy = false
        var isSitting = false
        /// -1 to 1, the foot that is lifted while it waddles.
        var step: Double = 0
    }

    /// A penguin on its belly, head to the right. The origin is where the belly touches the snow.
    private static func slider(scarf: Color, phase: Double, in context: GraphicsContext) {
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

    /// An upright penguin, facing right. The origin is the middle of its body, so it can roll over.
    private static func standing(scarf: Color, pose: Pose, in context: GraphicsContext) {
        let footY: CGFloat = pose.isSitting ? 40 : 47
        let feet: [(CGFloat, CGFloat, CGFloat)] =
            pose.isSitting
            ? [(26, footY + 2, 28), (44, footY - 1, 24)]
            : [(-13, footY - max(0, pose.step) * 6, 25), (13, footY - max(0, -pose.step) * 6, 25)]
        for (x, y, width) in feet { context.paint(.oval(x, y, width, 11), Paint.carrot, outline: 1.3) }
        for side in [-1.0, 1.0] {
            let swing = side * pose.flap
            context.tube(
                .curve([(side * 29, -14), (side * 40, 2), (side * 44, 16 + swing)]), 11, Paint.iron.lighter(0.1),
                edge: 14)
        }
        context.paint(
            .blob([(0, -30), (-26, -22), (-33, 4), (-27, 34), (0, 44), (27, 34), (33, 4), (26, -22)]), Paint.iron)
        context.fill(
            .blob([(4, -14), (-16, -8), (-21, 10), (-13, 34), (4, 39), (19, 32), (24, 10), (20, -8)]),
            with: .color(Paint.snow))
        context.tube(.curve([(-27, -24), (0, -17), (27, -24)]), 10, scarf, edge: 13)
        context.tube(.curve([(15, -19), (22, 0), (16, 15)]), 9, scarf, edge: 12)
        var head = context
        head.translateBy(x: 0, y: -26)
        head.rotate(by: .radians(pose.headTilt))
        head.paint(.circle(0, -20, 24), Paint.iron)
        head.fill(.blob([(4, -32), (-12, -28), (-15, -16), (4, -8), (19, -16), (16, -28)]), with: .color(Paint.snow))
        head.eyes(6, -22, apart: 15, size: 2.8, closedLeft: pose.isDizzy, closedRight: pose.isDizzy)
        head.paint(.polygon([(5, -17), (24, -14), (5, -9)]), Paint.carrot, outline: 1.2)
    }
}
