import MerryCore
import SwiftUI

/// Räuchermännchen: an Erzgebirge incense smoker pops up at the bottom edge, puffs smoke and blows four smoke rings that
/// drift up and nudge the lights.
enum SmokerManShow: SurpriseShow {
    static let stills = [(name: "smoker-man", time: 7.0), (name: "smoker-man-2", time: 11.4)]

    private static let arrives = 1.4
    private static let firstRing = 3.2
    private static let ringGap = 1.6
    private static let ringCount = 4
    private static let ringFlight = 2.6
    private static let proud = 10.9
    private static let leaves = 12.3
    /// How far below the edge he waits, more than his height.
    private static let hideDepth: CGFloat = 260
    /// Where the rings stop, below the top edge where the garland hangs.
    private static let ceiling: CGFloat = 70

    private static let wood = Color(hex: 0xE6B678)
    private static let darkWood = Color(hex: 0x8A5A33)
    private static let leather = Color(hex: 0x3B2A2F)
    private static let smoke = Color(hex: 0xDCE5F0)

    private static func launch(_ ring: Int) -> Double { firstRing + Double(ring) * ringGap }
    private static func hit(_ ring: Int) -> Double { launch(ring) + ringFlight }

    /// The mouth of the little man. His feet stand on the ground.
    private static func mouth(_ set: StageSet) -> CGPoint {
        CGPoint(x: set.x(set.size.width * 0.3), y: set.ground - 142)
    }

    /// The middle of a smoke ring when it has flown `progress` of its way up.
    private static func ringCenter(_ ring: Int, _ progress: Double, _ set: StageSet) -> CGPoint {
        let mouth = mouth(set)
        let direction: CGFloat = set.isMirrored ? -1 : 1
        let rise = 1 - pow(1 - progress, 1.6)
        return CGPoint(
            x: mouth.x + direction * (progress * 120 + sin(progress * 5 + Double(ring)) * 14),
            y: mouth.y + (ceiling - mouth.y) * rise)
    }

    static func emblem(_ box: GraphicsContext) {
        var man = box
        man.translateBy(x: 24, y: 0)
        man.paint(.box(-15, 56, 30, 6, round: 3), darkWood, outline: 1.2)
        man.paint(lathe([(6, 30), (9, 36), (12, 56)]), Paint.pine)
        man.paint(.box(-10, 44, 20, 4, round: 1.5), Paint.cocoa, outline: 1)
        man.ball(0, 25, 9, Paint.skin, outline: 1.3)
        man.paint(.blob([(-7, 27), (-9, 34), (0, 38), (9, 34), (7, 27), (0, 29)]), Paint.snow, outline: 1.1)
        man.fill(.oval(0, 33, 4.4, 5), with: .color(Paint.ink))
        man.fill(.circle(-3.2, 22.5, 1.2), with: .color(Paint.ink))
        man.fill(.circle(3.2, 22.5, 1.2), with: .color(Paint.ink))
        man.paint(.oval(0, 17, 26, 5), Paint.forest, outline: 1.2)
        man.paint(.blob([(-9, 18), (-8, 8), (0, 5), (8, 8), (9, 18), (0, 20)]), Paint.forest, outline: 1.2)
        man.ink(.curve([(7, 12), (13, 6), (14, 11)]), 2, Paint.cranberry)
        for (x, y, radius) in [(34.0, 29.0, 3.4), (39, 23.0, 4.4)] {
            box.fill(.circle(x, y, radius), with: .color(smoke))
            box.ink(.circle(x, y, radius), 1, Paint.frost)
        }
        box.ink(.oval(46, 11, 15, 8), 3.4, Paint.ink.opacity(0.6))
        box.ink(.oval(46, 11, 15, 8), 2.4, .white)
    }

    static func effects(_ set: StageSet) -> GarlandEffects {
        // The rings drift the way the little man looks, so they push the garland that way.
        let strength: Double = set.isMirrored ? 45 : -45
        let pushes = (0..<ringCount).compactMap { ring -> GarlandEffects.Push? in
            let age = set.time - hit(ring)
            guard age > -0.15, age < 0.4 else { return nil }
            return .init(center: CGPoint(x: ringCenter(ring, 1, set).x, y: 30), reach: 360, strength: strength)
        }
        return GarlandEffects(pushes: pushes)
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let rise = set.ease(0.1, arrives)
        let sink = set.ease(leaves, leaves + 1.3)
        let landing = set.time > arrives ? exp(-(set.time - arrives) * 5) * sin((set.time - arrives) * 14) : 0
        var man = context
        man.translateBy(x: mouth(set).x, y: set.ground + hideDepth * (1 - rise + sink))
        man.scaleBy(x: set.isMirrored ? -1 : 1, y: 1 + 0.05 * landing)
        draw(man: man, set)
        let origin = mouth(set)
        puffs(from: origin, set, context)
        for ring in 0..<ringCount { smokeRing(ring, set, context) }
    }

    /// How full his chest is and how far open his mouth, summed over the rings.
    private struct Breath {
        var chest: CGFloat = 1
        var mouth: CGFloat = 4.5
        var cheeks: CGFloat = 0
        var lean: Double = 0
    }

    private static func breath(_ set: StageSet) -> Breath {
        var breath = Breath()
        for ring in 0..<ringCount {
            let inhale = set.ease(launch(ring) - 0.8, launch(ring))
            let blow = set.progress(launch(ring), launch(ring) + 0.45)
            let held = inhale * (1 - blow)
            breath.chest += 0.07 * held
            breath.mouth += -1.5 * held + 6 * sin(.pi * blow)
            breath.cheeks += 4 * held
            breath.lean += -0.07 * held + 0.06 * sin(.pi * blow)
        }
        return breath
    }

    private static func lathe(_ profile: [(CGFloat, CGFloat)]) -> Path {
        .blob(profile + profile.reversed().map { (-$0.0, $0.1) })
    }

    private static func draw(man context: GraphicsContext, _ set: StageSet) {
        let breath = breath(set)
        let pride = set.ease(proud, proud + 0.5) * (1 - set.ease(leaves - 0.2, leaves + 0.3))
        let chest = breath.chest + 0.08 * pride

        context.paint(.box(-60, -16, 120, 16, round: 7), darkWood)
        context.paint(.box(-52, -24, 104, 12, round: 6), wood)
        context.gloss(.box(-46, -21, 40, 3, round: 1.5), 0.45)
        for x: CGFloat in [-36, 8] { context.paint(.box(x, -50, 28, 28, round: 9), leather) }

        var body = context
        body.translateBy(x: 0, y: -44)
        body.scaleBy(x: chest, y: 1 + (chest - 1) * 0.5)
        body.translateBy(x: 0, y: 44)
        body.paint(lathe([(22, -140), (32, -134), (37, -114), (40, -90), (45, -64), (50, -42)]), Paint.pine)
        body.gloss(.oval(-26, -92, 7, 56), 0.22)
        body.ink(.line([(0, -134), (0, -90)]), 1.2, Paint.forest)
        body.paint(.box(-43, -88, 86, 13, round: 4), Paint.cocoa, outline: 1.3)
        body.paint(.box(-9, -91, 18, 19, round: 4), Paint.gold, outline: 1.3)
        body.paint(.box(-4, -86, 8, 9, round: 2), Paint.cocoa, outline: 1)
        for y: CGFloat in [-124, -108] { body.ball(0, y, 3.8, Paint.gold, outline: 1.1) }
        body.paint(.oval(0, -138, 66, 18), Paint.cranberry, outline: 1.3)
        arms(set, pride: pride, in: body)

        var head = context
        head.translateBy(x: 0, y: -134 - 4 * pride)
        head.rotate(by: .radians(breath.lean + sin(set.time * 1.3) * 0.02))
        head.translateBy(x: 0, y: 134)
        face(set, breath: breath, isHappy: pride > 0.3, in: head)
        hat(in: head)
        if pride > 0.01 { glints(set, pride: pride, in: context) }
    }

    private static func arms(_ set: StageSet, pride: Double, in context: GraphicsContext) {
        context.tube(.curve([(-34, -126), (-50, -104), (-48, -84)]), 15, Paint.pine, edge: 18)
        context.ball(-48, -80, 7.5, Paint.skin, outline: 1.3)
        // The long pipe rests in his right hand, its bowl low and in front.
        context.tube(.line([(40, -104), (100, -50)]), 4.5, Paint.cocoa, edge: 7.5)
        context.paint(.polygon([(91, -52), (109, -52), (106, -34), (94, -34)]), Paint.cocoa, outline: 1.3)
        context.paint(.oval(100, -52, 19, 6), Paint.cocoa.darker(0.3), outline: 1.1)
        context.fill(.circle(100, -52, 2.6), with: .color(Paint.carrot))
        context.tube(.curve([(34, -126), (54, -108), (58, -92)]), 15, Paint.pine, edge: 18)
        context.ball(58, -88, 7.5, Paint.skin, outline: 1.3)
    }

    private static func face(
        _ set: StageSet, breath: Breath, isHappy: Bool, in context: GraphicsContext
    ) {
        let isBlinking = set.time.truncatingRemainder(dividingBy: 2.9) < 0.14
        context.ball(0, -162, 28, Paint.skin)
        context.gloss(.oval(-12, -178, 11, 6), 0.4)
        for side: CGFloat in [-1, 1] {
            let puff = 6 + breath.cheeks
            context.fill(.circle(side * 17, -156, puff), with: .color(Paint.blush.opacity(0.65)))
        }
        context.ball(0, -160, 5.5, Paint.blush, outline: 1.2)
        context.eyes(
            0, -168, apart: 24, size: 3.4, closedLeft: isHappy || isBlinking, closedRight: isHappy || isBlinking)
        for side: CGFloat in [-1, 1] {
            context.ink(.curve([(side * 15, -178), (side * 9, -181), (side * 4, -178)]), 2, Paint.cocoa)
        }
        context.paint(
            .blob([
                (-24, -156), (-30, -142), (-24, -124), (0, -116), (24, -124), (30, -142), (24, -156), (11, -152),
                (0, -155), (-11, -152),
            ]), Paint.snow)
        // The hole in his mouth is where the smoke comes out.
        let hole = breath.mouth
        context.fill(.oval(0, -141, hole * 2, hole * 2.3), with: .color(Paint.ink))
        context.fill(.oval(0, -140, hole * 1.1, hole * 1.3), with: .color(Paint.wine))
        context.ink(.oval(0, -141, hole * 2, hole * 2.3), 1.2, Paint.shade)
    }

    private static func hat(in context: GraphicsContext) {
        context.paint(.oval(0, -186, 84, 16), Paint.forest)
        context.paint(
            .blob([(-30, -188), (-27, -208), (-14, -222), (0, -224), (14, -222), (27, -208), (30, -188), (0, -182)]),
            Paint.forest)
        context.tube(.curve([(-29, -194), (0, -189), (29, -194)]), 4, Paint.gold, edge: 7)
        context.tube(.curve([(24, -196), (40, -222), (46, -206)]), 5, Paint.cranberry, edge: 8)
        context.gloss(.oval(-12, -212, 8, 12), 0.25)
    }

    private static func glints(_ set: StageSet, pride: Double, in context: GraphicsContext) {
        for (index, spot) in [(-64.0, -176.0), (66.0, -168.0), (-52.0, -120.0)].enumerated() {
            let size = 7 + 3 * sin(set.time * 2 + Double(index) * 2)
            context.fill(
                .star(spot.0, spot.1, outer: size, inner: size * 0.35, points: 4),
                with: .color(Paint.gold.lighter(0.3).opacity(pride)))
        }
    }

    private static func ease(_ start: Double, _ end: Double, at time: Double) -> Double {
        let value = min(1, max(0, (time - start) / (end - start)))
        return value * value * (3 - 2 * value)
    }

    /// The thin curls that rise from the incense all the time.
    private static func puffs(from mouth: CGPoint, _ set: StageSet, _ context: GraphicsContext) {
        let life = 2.6
        let rate = 9.0
        let direction: CGFloat = set.isMirrored ? -1 : 1
        let newest = Int(set.time * rate)
        for puff in max(0, newest - Int(life * rate))...newest {
            let born = Double(puff) / rate
            let age = set.time - born
            let steam = ease(arrives, arrives + 0.8, at: born) - ease(proud, proud + 0.8, at: born)
            guard age >= 0, age < life, steam > 0.01 else { continue }
            let fade = steam * min(1, age * 4) * (1 - age / life)
            let x = mouth.x + direction * (age * 46 + 12) + sin(age * 2.4 + Double(puff) * 1.7) * (4 + age * 9)
            let y = mouth.y - 8 - age * 58
            let radius = 5 + age * 9
            context.fill(.circle(x, y, radius + 1.5), with: .color(Paint.iron.opacity(0.22 * fade)))
            context.fill(.circle(x, y, radius), with: .color(smoke.opacity(0.85 * fade)))
        }
    }

    private static func smokeRing(_ ring: Int, _ set: StageSet, _ context: GraphicsContext) {
        let age = set.time - launch(ring)
        guard age >= 0, age < ringFlight else { return }
        let progress = age / ringFlight
        let center = ringCenter(ring, progress, set)
        let radius = 10 + 88 * pow(progress, 0.8)
        let squash = 0.42 + 0.1 * sin(age * 2 + Double(ring))
        let thickness = radius * 0.26
        let fade = min(1, age * 6) * (1 - ease(0.86, 1, at: progress))
        let shape = Path.oval(center.x, center.y, radius * 2, radius * 2 * squash)
        context.ink(shape, thickness + 3, Paint.iron.opacity(0.5 * fade))
        context.ink(shape, thickness, smoke.opacity(0.95 * fade))
        context.ink(
            .oval(center.x - 1, center.y - thickness * 0.15, radius * 2, radius * 2 * squash), thickness * 0.35,
            .white.opacity(0.8 * fade))
    }
}
