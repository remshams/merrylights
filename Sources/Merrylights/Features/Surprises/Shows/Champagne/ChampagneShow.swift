import MerryCore
import SwiftUI

/// The lucky pig shakes a bottle until the cork goes off. It bounces between the charms of the garland, knocks out a
/// light and falls back into the bottle. The pig sits down on it, and that holds for about a second.
enum ChampagneShow: SurpriseShow {
    static let stills = [
        (name: "champagne", time: 7.5), (name: "champagne-2", time: 10.4), (name: "champagne-3", time: 11.9),
    ]

    static func emblem(_ box: GraphicsContext) {
        var bottle = box
        bottle.translateBy(x: 24, y: 62)
        bottle.rotate(by: .degrees(14))
        bottle.scaleBy(x: 0.2, y: 0.2)
        Foam.draw(
            [(-16, -250, 22), (14, -262, 26), (-4, -286, 24), (24, -296, 15), (-24, -276, 12)], in: bottle)
        drawBottle(bulge: 0, fizz: 1, time: 0, in: bottle)
        var cork = box
        cork.translateBy(x: 53, y: 18)
        cork.rotate(by: .degrees(35))
        cork.scaleBy(x: 0.42, y: 0.42)
        drawCork(in: cork)
    }

    // MARK: Timing

    private static let arrives = 1.5
    private static let shakes = 2.3
    private static let letsGo = 4.2
    private static let coversUp = 4.9
    private static let calms = 5.6
    private static let pops = 6.1
    /// When the cork hits the garland, and where, as a fraction of the way across the screen.
    private static let hits = [(time: 6.4, x: 0.47), (time: 6.75, x: 0.35), (time: 7.1, x: 0.44)]
    private static let plugs = 8.4
    private static let jumps = 9.5
    private static let sits = 10.1
    private static let rumbles = 10.6
    private static let blastsOff = 11.6
    private static let isGone = 12.5
    private static let sinks = 13.1
    /// The light that the cork hit first comes back once, and slowly.
    private static let lightReturns = 9.2

    private static let pigScale: CGFloat = 1.35
    private static let bottleScale: CGFloat = 1.15
    private static let mouthHeight: CGFloat = 236
    /// How far left of the bottle the pig holds it, and how much farther it backs off.
    private static let reach: CGFloat = 92
    private static let distance: CGFloat = 62

    private static func bottleX(_ set: StageSet) -> CGFloat { set.size.width * 0.4 }

    private static func mouth(_ set: StageSet) -> CGPoint {
        CGPoint(x: bottleX(set), y: set.ground - mouthHeight * bottleScale)
    }

    // MARK: Garland

    /// The light on the top side that a hit of the cork meets, or another charm when none is a light.
    private static func charm(hit index: Int, _ set: StageSet) -> HungCharm? {
        set.breakableCharms.nearest(to: set.x(set.size.width * hits[index].x))
    }

    /// Where the cork hits, as a point of a show that runs left to right.
    private static func bumper(_ index: Int, _ set: StageSet) -> CGPoint {
        guard let garland = set.garland, let charm = charm(hit: index, set) else {
            return CGPoint(x: set.size.width * hits[index].x, y: StageSet.garlandHeight)
        }
        let center = charm.center(size: garland.charmSize)
        return CGPoint(x: set.x(center.x), y: center.y)
    }

    static func effects(_ set: StageSet) -> GarlandEffects {
        var effects = GarlandEffects()
        func push(at x: CGFloat, reach: CGFloat, strength: Double) {
            effects.pushes.append(
                .init(
                    center: CGPoint(x: set.x(x), y: StageSet.garlandHeight), reach: reach,
                    strength: set.isMirrored ? -strength : strength))
        }
        for (index, hit) in hits.enumerated() where (hit.time..<hit.time + 0.25).contains(set.time) {
            push(at: set.size.width * hit.x, reach: 220, strength: index.isMultiple(of: 2) ? -130 : 130)
        }
        // The pig flies through the garland and pushes the charms apart.
        let crash = crash(set)
        if (crash - 0.05..<crash + 0.35).contains(set.time) {
            for side in [-1.0, 1] { push(at: bottleX(set) + side * 110, reach: 260, strength: side * -110) }
        }
        if set.time > hits[0].time {
            effects.brokenOrder = charm(hit: 0, set)?.order
            effects.brokenPower = set.ease(lightReturns, lightReturns + 0.8)
        }
        return effects
    }

    // MARK: Show

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let stage = set.mirrored(context)
        let time = set.time
        let mouth = mouth(set)
        Foam.Jet(start: pops, end: plugs, speed: 820, spread: 0.34).draw(from: mouth, set, in: stage)
        Foam.Jet(start: blastsOff, end: isGone, speed: 1150, spread: 0.24).draw(from: mouth, set, in: stage)
        // On top of the bottle the pig sits behind the cork.
        if time >= jumps { pig(set, stage) }
        bottle(set, stage)
        if time < jumps { pig(set, stage) }
        cork(set, stage)
        puddle(set, stage)
        for (index, hit) in hits.enumerated() {
            stage.impactStars(at: bumper(index, set), age: time - hit.time, count: 12, reach: 70)
        }
        stage.impactStars(at: CGPoint(x: mouth.x, y: 40), age: time - crash(set), count: 18, reach: 130)
        clover(set, stage)
    }

    /// How hard the pig shakes the bottle. It goes on shaking alone when the pig lets go.
    private static func shaking(_ set: StageSet) -> Double {
        set.ease(shakes, shakes + 0.5) * (1 - set.ease(calms - 0.25, calms))
    }

    /// How close the bottle is to blowing the pig off.
    private static func rumbling(_ set: StageSet) -> Double {
        set.time < blastsOff ? set.ease(rumbles, blastsOff) : 0
    }

    /// How far the cork has crept out before it pops.
    private static func creeping(_ set: StageSet) -> Double { set.time < pops ? set.ease(letsGo, pops) : 0 }

    /// What is left of a jolt, swinging around 0.
    private static func jolt(_ set: StageSet, since start: Double) -> Double {
        set.time > start ? exp(-(set.time - start) * 6) * cos((set.time - start) * 20) : 0
    }

    private static func currentBottleX(_ set: StageSet) -> CGFloat {
        let start: CGFloat = -60
        return start + (bottleX(set) - start) * (1 - pow(1 - set.progress(0, arrives), 2))
    }

    /// `context` moved to the foot of the bottle, with its tilt and size at this moment.
    private static func bottleFrame(_ set: StageSet, _ context: GraphicsContext) -> GraphicsContext {
        let time = set.time
        let (shake, rumble) = (shaking(set), rumbling(set))
        let recoil = jolt(set, since: pops) + jolt(set, since: blastsOff) - 0.6 * jolt(set, since: plugs)
        var frame = context
        frame.translateBy(
            x: currentBottleX(set) + sin(time * 43) * 4 * rumble,
            y: set.ground + 420 * set.ease(sinks, set.duration - 0.1) - abs(sin(time * 15)) * 30 * shake)
        let wobble = -0.06 * sin(time * 9) * (1 - set.progress(arrives - 0.3, arrives))
        frame.rotate(by: .radians(sin(time * 15) * 0.17 * shake + sin(time * 37) * 0.03 * rumble + wobble))
        frame.scaleBy(x: bottleScale * (1 + 0.1 * recoil), y: bottleScale * (1 - 0.12 * recoil))
        return frame
    }

    private static func bottle(_ set: StageSet, _ context: GraphicsContext) {
        let (creep, rumble) = (creeping(set), rumbling(set))
        drawBottle(
            bulge: 9 * creep + 15 * rumble, fizz: 0.25 + 0.75 * max(creep, rumble), time: set.time,
            in: bottleFrame(set, context))
    }

    // MARK: Cork

    /// The cork is in the bottle, flies, sits in the bottle again, and flies off under the pig.
    private static func cork(_ set: StageSet, _ context: GraphicsContext) {
        var cork = context
        switch set.time {
        case ..<pops, plugs..<blastsOff:
            cork = bottleFrame(set, context)
            cork.translateBy(x: 0, y: -mouthHeight - 2 - 9 * creeping(set) - 7 * rumbling(set))
        case ..<plugs:
            let flight = flight(set)
            cork.translateBy(x: flight.place.x, y: flight.place.y)
            cork.rotate(by: .radians(flight.angle))
            cork.scaleBy(x: bottleScale, y: bottleScale)
        case ..<isGone:
            let pig = pose(set).place
            cork.translateBy(x: pig.x, y: pig.y + 34)
            cork.scaleBy(x: bottleScale, y: bottleScale)
        default: return
        }
        drawCork(in: cork)
    }

    /// From the bottle to the first charm, on to the others, and in a high fall back into the bottle.
    private static func flight(_ set: StageSet) -> (place: CGPoint, angle: Double) {
        let bumpers = hits.indices.map { bumper($0, set) }
        let stops = [mouth(set)] + bumpers.map { CGPoint(x: $0.x, y: $0.y + 26) } + [mouth(set)]
        let times = [pops] + hits.map(\.time) + [plugs]
        let leg = times.dropLast().lastIndex { set.time >= $0 } ?? 0
        let way = set.progress(times[leg], times[leg + 1])
        let (from, to) = (stops[leg], stops[leg + 1])
        let straight = from.mixed(with: to, by: way)
        switch leg {
        case 0: return (straight, 0.3)
        case hits.count:
            // It turns over twice and lands upright.
            return (CGPoint(x: straight.x, y: from.y + (to.y - from.y) * way * way), (1 - way) * -4 * .pi)
        default: return (CGPoint(x: straight.x, y: straight.y + 90 * sin(way * .pi)), set.time * 16)
        }
    }

    // MARK: Pig

    private static func pig(_ set: StageSet, _ context: GraphicsContext) {
        guard set.time < isGone else { return }
        let pose = pose(set)
        var pig = context
        pig.translateBy(x: pose.place.x, y: pose.place.y)
        pig.rotate(by: .radians(pose.angle))
        pig.scaleBy(x: pigScale, y: pigScale * pose.stretch)
        LuckyPig.draw(pose, in: pig)
    }

    private static let hug = (left: CGPoint(x: 58, y: -108), right: CGPoint(x: 53, y: -78))
    private static let hiding = (left: CGPoint(x: -18, y: -146), right: CGPoint(x: 34, y: -146))

    private static func pose(_ set: StageSet) -> LuckyPig.Pose {
        switch set.time {
        case ..<letsGo: openingPose(set)
        case ..<jumps: watchingPose(set)
        default: sittingPose(set)
        }
    }

    /// The pig brings the bottle, has an idea and shakes.
    private static func openingPose(_ set: StageSet) -> LuckyPig.Pose {
        let time = set.time
        var pose = LuckyPig.Pose()
        pose.place = CGPoint(x: currentBottleX(set) - reach, y: set.ground)
        (pose.leftHand, pose.rightHand) = hug
        if time < arrives {
            pose.stride = time * 13
            pose.angle = 0.1 * (1 - set.progress(arrives - 0.3, arrives))
            pose.gaze.x = 1
        } else if time < shakes {
            // A look at the cork, then one at you.
            if time < shakes - 0.35 { pose.gaze = CGPoint(x: 0.8, y: -1) }
            pose.mouth = .grin
        } else {
            let shake = shaking(set)
            let lift = abs(sin(time * 15)) * 22 * shake
            pose.place.y -= abs(sin(time * 15 + 0.6)) * 9 * shake
            pose.angle = sin(time * 15 + 0.5) * 0.09 * shake
            pose.leftHand.y -= lift
            pose.rightHand.y -= lift
            pose.gaze.x = 0.5
            pose.mouth = .grin
        }
        return pose
    }

    /// The pig backs off, hides its face, cheers in the shower, and stops when the shower does.
    private static func watchingPose(_ set: StageSet) -> LuckyPig.Pose {
        let time = set.time
        let back = set.ease(letsGo, coversUp)
        var pose = LuckyPig.Pose()
        pose.place = CGPoint(x: bottleX(set) - reach - distance * back, y: set.ground)
        pose.foam = set.ease(pops + 1, plugs)
        pose.eyes = .wide
        if time < pops {
            let hide = set.ease(coversUp, coversUp + 0.3)
            // One eye wants to know why it got so quiet.
            let peek = 16 * set.ease(calms + 0.1, calms + 0.3)
            pose.stride = time < coversUp ? time * 14 : nil
            pose.leftHand = hug.left.mixed(with: hiding.left, by: hide)
            pose.rightHand = hug.right.mixed(with: hiding.right, by: hide)
            pose.rightHand.y += peek
            pose.gaze.x = 0.9
            pose.mouth = .worry
            pose.angle = -0.05 * back
            return pose
        }
        let joy = set.ease(pops + 0.35, pops + 0.7)
        let calm = set.ease(plugs + 0.5, plugs + 0.8)
        let wave = 10 * sin(min(time, plugs) * 16)
        let raised = (left: CGPoint(x: -66, y: -178 - wave), right: CGPoint(x: 70, y: -178 + wave))
        let resting = LuckyPig.Pose()
        pose.leftHand = hiding.left.mixed(with: raised.left, by: joy).mixed(with: resting.leftHand, by: calm)
        pose.rightHand = hiding.right.mixed(with: raised.right, by: joy).mixed(with: resting.rightHand, by: calm)
        pose.angle = -0.12 * (1 - joy)
        if time < plugs {
            // The hops die down with the shower, so it lands before the cork does.
            pose.place.y -= 34 * joy * abs(sin((time - pops) * 8)) * (1 - set.ease(plugs - 0.3, plugs))
            if joy > 0.5 { pose.eyes = .happy }
            pose.mouth = joy > 0.3 ? .laugh : .gasp
        } else if time < plugs + 0.7 {
            pose.gaze = CGPoint(x: 1, y: -0.7)
            pose.mouth = .gasp
        } else {
            pose.mouth = .grin
        }
        return pose
    }

    /// The pig jumps onto the cork, is pleased, feels something, and leaves.
    private static func sittingPose(_ set: StageSet) -> LuckyPig.Pose {
        let time = set.time
        let from = CGPoint(x: bottleX(set) - reach - distance, y: set.ground)
        let seat = CGPoint(x: bottleX(set), y: mouth(set).y - 24 * bottleScale)
        let way = set.progress(jumps, sits)
        var pose = LuckyPig.Pose()
        pose.foam = 1
        pose.place = from.mixed(with: seat, by: way)
        pose.place.y -= 240 * sin(way * .pi) * (1 - 0.25 * way)
        pose.isSitting = way > 0.6
        switch time {
        case ..<sits: pose.mouth = .grin
        case ..<(rumbles + 0.3):
            pose.stretch = 1 - 0.16 * jolt(set, since: sits)
            pose.leftHand = CGPoint(x: -20, y: -74)
            pose.rightHand = CGPoint(x: 20, y: -74)
            pose.eyes = .happy
        case ..<blastsOff:
            pose.leftHand = CGPoint(x: -34, y: -44)
            pose.rightHand = CGPoint(x: 34, y: -44)
            pose.gaze.y = 1
            pose.eyes = .wide
            pose.mouth = .worry
        default:
            pose.place.y -= climb(set) * height(at: time)
            pose.leftHand = CGPoint(x: -62, y: -40)
            pose.rightHand = CGPoint(x: 62, y: -40)
            pose.stretch = 1.12
            pose.eyes = .wide
            pose.mouth = .gasp
        }
        let rumble = rumbling(set)
        pose.place.x += sin(time * 43) * 5 * rumble
        pose.place.y -= 7 * bottleScale * rumble
        pose.angle = sin(time * 31) * 0.05 * rumble
        return pose
    }

    /// How far the pig flies until it is gone. A taller screen needs a faster pig.
    private static func climb(_ set: StageSet) -> CGFloat { mouth(set).y * 1.6 }

    /// The part of the climb behind the pig at a moment. It gets faster and faster.
    private static func height(at time: Double) -> Double {
        let way = StageSet.progress(blastsOff, isGone, at: time)
        return 0.43 * way + 0.57 * way * way
    }

    /// When its head reaches the garland.
    private static func crash(_ set: StageSet) -> Double {
        let head: CGFloat = 260
        let moments = stride(from: blastsOff, to: isGone, by: 1 / 60)
        return moments.first { mouth(set).y - climb(set) * height(at: $0) < head } ?? isGone
    }

    // MARK: Around the bottle

    /// What came down of the foam. It hides the feet of the bottle and dries up before the bottle goes.
    private static func puddle(_ set: StageSet, _ context: GraphicsContext) {
        let size = set.ease(pops + 0.6, plugs) * (1 - set.ease(set.duration - 1.2, set.duration - 0.1))
        guard size > 0.01 else { return }
        let count = 18
        let bubbles = (0..<count).map { index -> Foam.Bubble in
            let place = Double(index) / Double(count - 1) * 2 - 1
            let radius = (11 + 15 * scatter(index, 41)) * (1 - 0.55 * place * place) * size
            return (
                x: bottleX(set) + 10 + place * 250 * size,
                y: set.ground - radius * 0.35 + sin(set.time * 3 + Double(index)) * 1.2, radius: radius
            )
        }
        Foam.draw(bubbles, in: context)
    }

    /// The pig's clover comes down after it.
    private static func clover(_ set: StageSet, _ context: GraphicsContext) {
        let age = set.time - blastsOff - 0.7
        guard age > 0 else { return }
        let place = CGPoint(x: bottleX(set) + 90 + sin(age * 4) * 46, y: -30 + age * (set.ground + 60) / 1.6)
        context.picture(at: place, size: 44, angle: sin(age * 4 + 1) * 0.5) {
            CharmArt.draw(.clover, variant: 0, isLit: false, in: $0)
        }
    }

    // MARK: Bottle and cork

    private static let glass = Color(hex: 0x1F6B45)

    private static func bottleShape(bulge: CGFloat) -> Path {
        let belly = 38 + bulge
        let round = belly + bulge * 0.4
        return Path { path in
            path.move(to: CGPoint(x: -34, y: 0))
            path.addQuadCurve(to: CGPoint(x: -belly, y: -14), control: CGPoint(x: -38, y: 0))
            path.addCurve(
                to: CGPoint(x: -38, y: -112), control1: CGPoint(x: -round, y: -46), control2: CGPoint(x: -round, y: -84)
            )
            path.addCurve(
                to: CGPoint(x: -13, y: -186), control1: CGPoint(x: -38, y: -148), control2: CGPoint(x: -15, y: -152))
            path.addLine(to: CGPoint(x: -12, y: -mouthHeight))
            path.addLine(to: CGPoint(x: 12, y: -mouthHeight))
            path.addLine(to: CGPoint(x: 13, y: -186))
            path.addCurve(
                to: CGPoint(x: 38, y: -112), control1: CGPoint(x: 15, y: -152), control2: CGPoint(x: 38, y: -148))
            path.addCurve(
                to: CGPoint(x: belly, y: -14), control1: CGPoint(x: round, y: -84), control2: CGPoint(x: round, y: -46))
            path.addQuadCurve(to: CGPoint(x: 34, y: 0), control: CGPoint(x: 38, y: 0))
            path.closeSubpath()
        }
    }

    /// The bottle stands on the origin. `bulge` is how far the pressure blows it up, and `fizz` how clear its bubbles are.
    private static func drawBottle(bulge: CGFloat, fizz: Double, time: Double, in context: GraphicsContext) {
        let shape = bottleShape(bulge: bulge)
        context.paint(shape, glass, outline: 0)
        var inside = context
        inside.clip(to: shape)
        for index in 0..<26 {
            let way = (time * (0.5 + 0.9 * scatter(index, 21)) + scatter(index, 22)).truncatingRemainder(dividingBy: 1)
            let y = -10 - way * 200
            let x = (scatter(index, 23) * 2 - 1) * (y < -130 ? 9 : 32)
            inside.fill(.circle(x, y, 1.8 + scatter(index, 24) * 3), with: .color(Paint.warm.opacity(0.75 * fizz)))
        }
        // Gold foil around the neck.
        inside.fill(
            .box(-40, -mouthHeight - 4, 80, 62),
            with: .linearGradient(
                Gradient(colors: [Paint.gold.lighter(0.4), Paint.gold, Paint.amber.darker(0.1)]),
                startPoint: CGPoint(x: -14, y: 0), endPoint: CGPoint(x: 14, y: 0)))
        inside.ink(.curve([(-20, -176), (-7, -171), (0, -175), (7, -171), (20, -176)]), 1.6)
        for x in [-6.0, 1, 7] { inside.ink(.line([(x, -230), (x * 1.1, -184)]), 0.9, Paint.amber.darker(0.25)) }
        inside.paint(.box(-60, -100, 120, 58), Color(hex: 0xFFF6DF), outline: 1.3)
        for y in [-94.0, -48] { inside.ink(.line([(-60, y), (60, y)]), 1.6, Paint.gold) }
        context.paint(.star(0, -71, outer: 15, inner: 6.5), Paint.gold, outline: 1.2)
        context.ink(shape, 1.8)
        context.gloss(.blob([(-31, -106), (-27, -122), (-23, -112), (-25, -70), (-27, -30), (-32, -28)]), 0.35)
        context.paint(.box(-15, -mouthHeight - 3, 30, 9, round: 3), Paint.gold, outline: 1.4)
    }

    /// The cork stands on the origin, with its stem below.
    private static func drawCork(in context: GraphicsContext) {
        let color = Color(hex: 0xD9A566)
        context.paint(.box(-9, -4, 18, 16, round: 3), color, outline: 1.4)
        context.paint(
            .blob([(-14, -3), (-17, -13), (-11, -22), (0, -25), (11, -22), (17, -13), (14, -3), (0, 0)]), color,
            outline: 1.6)
        for (x, y) in [(-7.0, -10.0), (4, -7), (8, -14)] { context.fill(.circle(x, y, 1.3), with: .color(Paint.crust)) }
        context.paint(.oval(0, -22, 21, 7), Paint.cranberry, outline: 1.2)
    }
}
