import MerryCore
import SwiftUI

/// In Spain people eat a grape at each stroke of midnight, for twelve lucky months. The hamster takes part, but keeps
/// all twelve in its cheeks. Then it wants to go home, and home has a door.
enum TwelveGrapesShow: SurpriseShow {
    static let stills = [
        (name: "twelve-grapes", time: 7.0), (name: "twelve-grapes-midnight", time: 14.3),
        (name: "twelve-grapes-door", time: 18.8),
    ]

    static func emblem(_ box: GraphicsContext) {
        var pose = Hamster.Pose()
        (pose.left, pose.right) = (3, 3)
        pose.eyes = .happy
        pose.leftHand = CGPoint(x: -18, y: -62)
        pose.rightHand = CGPoint(x: 18, y: -62)
        var head = box
        head.translateBy(x: 32, y: 61)
        head.scaleBy(x: 0.26, y: 0.26)
        Hamster.head(pose, in: head)
        grape(at: CGPoint(x: 0, y: -70), radius: 17, in: head)
    }

    // MARK: Moments

    private static let opens = 1.2
    private static let stepsOut = 1.4
    private static let walks = 1.65
    private static let arrives = 2.6
    /// Full, it goes home.
    private static let leaves = 15.1
    private static let turnsAround = 16.0
    /// First it goes backwards, then with a run-up.
    private static let bumps = 16.25
    /// How long the cheeks stick to the door frame before it bounces off.
    private static let contact = 0.2
    private static let runsUp = 17.15
    private static let bumpsAgain = 17.6
    /// One cheek gets in, and the other one has to follow.
    private static let firstCheek = 18.25
    /// Two shoves move the other one a little, the third one does it.
    private static let shoves = [18.55, 18.83]
    private static let pops = 19.1
    private static let slams = 19.95
    /// What went in arrives at the bell.
    private static let thirteenth = 20.65
    private static let hatLands = 21.7
    private static let hiccups = 22.15
    private static let grapeRests = 22.75
    private static let grabs = 23.35
    private static let locks = 23.7
    private static let burps = 24.8
    private static let sinks = 25.8

    // MARK: Places, measured from the middle of the ground

    private static let clockX: CGFloat = -250
    private static let homeX: CGFloat = 75
    private static let standX: CGFloat = 262
    private static let plate: CGFloat = 78
    private static let scale: CGFloat = 1.15
    private static let grapeRadius: CGFloat = 13
    /// Where the grape stops that got away.
    private static let escape: CGFloat = 24
    /// The size of the hamster when it stands at the door, farther back.
    private static let depth = 0.8
    /// Above the hamster.
    private static let scrollPlace = CGPoint(x: 178, y: -318)

    // MARK: Sky

    /// They burst together, when the last grape is down.
    private static let bursts = GrapeMeal.midnight + 0.6
    static let rockets: [(x: CGFloat, scale: Double)] = [(0.2, 0.9), (0.52, 1.15), (0.83, 0.95)]

    static func addSky(_ set: StageSet, to batch: inout SpriteBatch) {
        for (index, rocket) in rockets.enumerated() {
            Fireworks.add(
                Fireworks.Rocket(x: rocket.x, seed: set.seed + index, scale: rocket.scale),
                age: set.time - bursts + Fireworks.rise, size: set.size, to: &batch)
        }
    }

    // MARK: Show

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        var stage = set.mirrored(context)
        let hidden = 1 - set.ease(0, 0.8) + set.ease(sinks, set.duration - 0.1)
        stage.translateBy(x: set.size.width / 2, y: set.ground - 6 + 600 * hidden)

        let clock = clock(set)
        var foot = stage
        foot.translateBy(x: clockX, y: 0)
        let tower = BellClock.frame(clock, foot)
        BellClock.draw(clock, isMirrored: set.isMirrored, in: tower)
        let pose = pose(set)
        let isAtTheDoor =
            set.time < walks || set.time >= bumpsAgain || (bumps..<bumps + contact).contains(set.time)
        // It stands in front of the open door, and behind the closed one.
        let isOutside = set.time > stepsOut && set.time < pops + 0.12
        if isOutside { BellClock.door(clock, in: tower) }
        if isAtTheDoor { atTheDoor(pose, set, tower) }
        looksOut(set, tower)
        if !isOutside { BellClock.door(clock, in: tower) }
        stand(set, stage)
        if !isAtTheDoor { hamster(pose, set, stage) }
        hat(set, tower)
        lostGrape(set, stage)
        for side in [-1.0, 1] {
            let cheek = CGPoint(x: side * 92, y: -172)
            for hit in [bumps, bumpsAgain] {
                foot.impactStars(at: cheek, age: set.time - hit, count: 7, reach: 64)
            }
        }
        foot.impactStars(
            at: BellClock.bell, age: set.time - GrapeMeal.stroke(10), count: 9, reach: 60)
        sound(set, foot)
        alarm(at: pose.place, set, stage)
        scrolls(set, stage)
    }

    /// A swing that starts at once and dies down.
    private static func swing(_ age: Double, speed: Double, drag: Double) -> Double {
        age > 0 ? sin(age * speed) * exp(-age * drag) : 0
    }

    // MARK: Clock

    private static func clock(_ set: StageSet) -> BellClock.Pose {
        let (time, midnight) = (set.time, GrapeMeal.midnight)
        var pose = BellClock.Pose()
        let ticks = [1.7, 2.3, 2.9].reduce(0) { $0 + set.ease($1, $1 + 0.12) }
        pose.hands = (ticks - 3) * 0.12
        let count = GrapeMeal.strokes(at: time)
        if count > 0 {
            let age = time - GrapeMeal.stroke(count)
            pose.strokes = Double(count - 1) + StageSet.ease(0, 0.2, at: age)
            pose.swing = (count.isMultiple(of: 2) ? -0.55 : 0.55) * swing(age, speed: 7.4, drag: 1.9)
            pose.stretch = 1 - 0.025 * swing(age, speed: 24, drag: 8)
        }
        // The bell takes a run-up for the last stroke.
        pose.swing +=
            0.7 * set.ease(midnight - 0.9, midnight - 0.25) * (1 - set.progress(midnight - 0.12, midnight))
        pose.door =
            set.ease(opens, opens + 0.25) - set.progress(slams, slams + 0.09)
            + set.progress(hiccups, hiccups + 0.08) - set.progress(locks, locks + 0.09)
        for bump in [bumps, bumpsAgain, firstCheek] + shoves {
            pose.lean += 0.02 * swing(time - bump, speed: 30, drag: 6)
            pose.stretch -= 0.02 * swing(time - bump, speed: 26, drag: 7)
        }
        if time > bumpsAgain, time < pops { pose.lean += 0.008 * sin(time * 40) }
        swallow(&pose, set)
        // It has eaten well.
        pose.swing += 0.22 * swing(time - burps, speed: 13, drag: 4)
        for jolt in [slams, hatLands, hiccups, locks, burps] {
            pose.stretch -= 0.05 * swing(time - jolt, speed: 22, drag: 6)
        }
        return pose
    }

    /// What went in climbs up inside the walls, rings the bell and comes out again in part.
    private static func swallow(_ pose: inout BellClock.Pose, _ set: StageSet) {
        guard set.time > firstCheek else { return }
        // In the end the clock has cheeks of its own, which breathe.
        let settles = set.ease(thirteenth + 0.1, thirteenth + 0.5)
        pose.bulgeHeight = settles > 0 ? 110 : 90 + 185 * set.ease(slams, thirteenth - 0.12)
        pose.bulge =
            66 * (0.12 * pushedIn(set) + 0.38 * set.ease(pops, pops + 0.16) + 0.5 * set.ease(slams, slams + 0.1))
            * (1 - set.ease(thirteenth - 0.12, thirteenth + 0.1))
            + (50 + 6 * sin(set.time * 3) + 34 * swing(set.time - burps, speed: 13, drag: 3)) * settles
        pose.lean += 0.05 * swing(set.time - pops, speed: 11, drag: 2.6)
        if set.time > thirteenth {
            pose.toss = 34 * sin(.pi * set.progress(thirteenth, thirteenth + 0.34))
            pose.swing = 0.8 * swing(set.time - thirteenth, speed: 9, drag: 1.7)
        }
        // Something knocks, and then it holds its breath before the hiccup.
        pose.lean += 0.02 * swing(set.time - hiccups + 0.42, speed: 34, drag: 9)
        pose.stretch += 0.05 * set.ease(hiccups - 0.25, hiccups - 0.04) * (1 - set.progress(hiccups, hiccups + 0.05))
    }

    /// The rings around the bell and the number of the stroke.
    private static func sound(_ set: StageSet, _ foot: GraphicsContext) {
        let count = GrapeMeal.strokes(at: set.time)
        guard count > 0 else { return }
        let isThirteenth = set.time >= thirteenth
        let isLast = count == GrapeMeal.count
        let age = set.time - (isThirteenth ? thirteenth : GrapeMeal.stroke(count))
        let life = isThirteenth ? 1.3 : isLast ? 1.1 : 0.8
        guard age < life else { return }
        let fade = 1 - StageSet.ease(life * 0.5, life, at: age)
        for side in [-1.0, 1] {
            for ring in 0..<3 {
                let radius = 75 + CGFloat(ring) * 21 + 58 * (1 - exp(-age * 4))
                let arc = Path { path in
                    path.addArc(
                        center: BellClock.bell, radius: radius, startAngle: .degrees(side > 0 ? -24 : 156),
                        endAngle: .degrees(side > 0 ? 24 : 204), clockwise: false)
                }
                foot.ink(arc, 6.5, Paint.ink.opacity(fade))
                foot.ink(arc, 3.6, Paint.gold.opacity(fade))
            }
        }
        let size = (1 - exp(-age * 9) * cos(age * 16)) * (isLast ? 1.3 : 1)
        var badge = foot
        badge.translateBy(x: 178, y: BellClock.bell.y - 34 - 16 * age / life)
        badge.scaleBy(x: set.isMirrored ? -size : size, y: size)
        badge.opacity = fade
        badge.paint(
            .star(0, 0, outer: 44, inner: 34, points: 12), isThirteenth ? Paint.cranberry : Paint.gold, outline: 2)
        badge.draw(
            Text(verbatim: isThirteenth ? "13?" : "\(count)")
                .font(.system(size: isThirteenth ? 28 : 34, weight: .black, design: .serif))
                .foregroundStyle(isThirteenth ? .white : Paint.ink), at: .zero)
    }

    // MARK: Grapes

    /// The places on the stand, in the order in which the grapes are eaten: from the top, and the middle one last.
    private static let pile: [CGPoint] = {
        let gap = grapeRadius * scale * 1.86
        return [[0, 1, 2], [0, 1, 2, 3], [0, 4, 1, 3, 2]].enumerated().flatMap { row, order in
            order.map {
                CGPoint(
                    x: standX + (CGFloat($0) - CGFloat(order.count - 1) / 2) * gap,
                    y: -plate - grapeRadius * scale - CGFloat(2 - row) * gap * 0.86)
            }
        }
    }()

    private static func stand(_ set: StageSet, _ stage: GraphicsContext) {
        let porcelain = Color(hex: 0xF4F1FA)
        stage.paint(
            .blob([
                (standX - 40, 0), (standX - 9, -16), (standX - 7, -plate + 8), (standX + 7, -plate + 8),
                (standX + 9, -16), (standX + 40, 0),
            ]), porcelain, outline: 1.8)
        stage.paint(.oval(standX, -plate + 3, 176, 26), Paint.gold, outline: 1.8)
        stage.paint(.oval(standX, -plate, 170, 21), porcelain, outline: 1.2)
        // The lowest first, so that the others lie on top of them.
        for index in pile.indices.reversed() where set.time < GrapeMeal.bites[index].picked {
            grape(at: pile[index], radius: grapeRadius * scale, in: stage)
        }
    }

    private static func grape(at place: CGPoint, radius: CGFloat, in context: GraphicsContext) {
        context.ball(place.x, place.y, radius, Hamster.grape, outline: 1.7)
        context.gloss(.oval(place.x - radius * 0.35, place.y - radius * 0.42, radius * 0.55, radius * 0.36), 0.8)
        context.fill(
            .circle(place.x + radius * 0.3, place.y - radius * 0.72, radius * 0.13), with: .color(Paint.cocoa))
    }

    /// The clock coughs one up. It rolls away, and it doesn't get far.
    private static func lostGrape(_ set: StageSet, _ stage: GraphicsContext) {
        guard set.time > hiccups, set.time < locks else { return }
        let stops: [(time: Double, x: CGFloat, lift: CGFloat)] = [
            (hiccups, clockX, 0), (hiccups + 0.3, -60, 70), (hiccups + 0.48, -10, 26), (grapeRests, escape, 0),
        ]
        let radius = grapeRadius * scale
        var place = CGPoint(x: escape, y: -radius)
        if let next = stops.firstIndex(where: { set.time < $0.time }) {
            let (from, to) = (stops[next - 1], stops[next])
            let way = set.progress(from.time, to.time)
            place.x = from.x + (to.x - from.x) * (to.lift > 0 ? way : 1 - (1 - way) * (1 - way))
            place.y -= 4 * to.lift * way * (1 - way)
        }
        // A long arm comes out of the dark.
        let reach = set.ease(grabs - 0.4, grabs) - set.ease(grabs + 0.12, locks - 0.04)
        let hand = CGPoint(x: clockX + (escape - clockX) * reach, y: -radius - 14)
        if set.time > grabs { place.x = hand.x }
        grape(at: place, radius: radius, in: stage)
        guard reach > 0.01 else { return }
        let start = CGPoint(x: clockX + 20, y: -62)
        let arm = Path.curve([
            (start.x, start.y), ((start.x + hand.x) / 2, start.y - 26 * reach), (hand.x, hand.y),
        ])
        // In the shade up to the door frame.
        let sill = clockX + BellClock.doorWidth / 2
        for (x, coat) in [(sill - 200, Hamster.coat.mix(with: BellClock.dark, by: 0.28)), (sill, Hamster.coat)] {
            var part = stage
            part.clip(to: .box(x, -300, x < sill ? 200 : 600, 320))
            part.tube(arm, 15, coat, edge: 19)
        }
        Hamster.hand(at: hand, in: stage)
    }

    /// It lost a grape, and that won't do.
    private static func looksOut(_ set: StageSet, _ tower: GraphicsContext) {
        guard set.time > hiccups, set.time < locks + 0.1 else { return }
        var pose = Hamster.Pose()
        (pose.left, pose.right) = (5, 5)
        pose.hasHat = false
        pose.gaze = CGPoint(x: 1, y: 0.6)
        pose.eyes = set.time < grabs + 0.1 ? .wide : .happy
        pose.mouth = set.time < hiccups + 0.25 ? .open : .shut
        pose.sway.y = 0.8 * swing(set.time - hiccups, speed: 17, drag: 4)
        pose.leftSqueeze = 0.35
        pose.rightSqueeze = 0.35
        // It is out for the grape.
        pose.hasRightArm = set.time < grabs - 0.4
        var room = tower
        room.clip(to: BellClock.doorway)
        room.translateBy(x: 0, y: -BellClock.step)
        room.scaleBy(x: 1.05, y: 1.05)
        var shadow = room
        shadow.opacity = 0.72
        shadow.drawLayer { Hamster.draw(pose, in: $0) }
        // The eyes shine in the dark.
        Hamster.eyes(pose, in: room)
    }

    // MARK: Hamster

    private static func hamster(_ pose: Hamster.Pose, _ set: StageSet, _ context: GraphicsContext) {
        var hamster = moved(context, to: pose)
        hamster.scaleBy(
            x: scale * pose.size * (2 - pose.stretch), y: scale * pose.size * pose.stretch)
        Hamster.draw(pose, in: hamster)
        for (index, bite) in GrapeMeal.bites.enumerated() {
            guard let place = GrapeMeal.place(of: bite, from: home(of: index, pose), at: set.time) else { continue }
            grape(at: place, radius: grapeRadius, in: hamster)
            // The fingers are in front of what they hold.
            if set.time < bite.carried { Hamster.hand(at: CGPoint(x: place.x + 5, y: place.y + 9), in: hamster) }
        }
    }

    private static func moved(_ context: GraphicsContext, to pose: Hamster.Pose) -> GraphicsContext {
        var moved = context
        moved.translateBy(x: pose.place.x, y: pose.place.y)
        moved.rotate(by: .radians(pose.angle))
        return moved
    }

    /// The place of a grape on the stand, as the hamster sees it.
    private static func home(of index: Int, _ pose: Hamster.Pose) -> CGPoint {
        CGPoint(x: (pile[index].x - pose.place.x) / scale, y: (pile[index].y - pose.place.y) / scale)
    }

    /// `tower` is the clock. The body fits through its door, the head only at first.
    private static func atTheDoor(_ pose: Hamster.Pose, _ set: StageSet, _ tower: GraphicsContext) {
        guard set.time > opens, set.time < slams + 0.09 else { return }
        var room = tower
        room.clip(to: BellClock.doorway)
        if set.time < walks {
            let size = 0.86 + (scale - 0.86) * set.ease(stepsOut, walks)
            var hamster = moved(set.time < stepsOut ? room : tower, to: pose)
            hamster.scaleBy(x: size, y: size)
            Hamster.draw(pose, in: hamster)
        } else {
            var hamster = moved(room, to: pose)
            hamster.scaleBy(x: scale * pose.size, y: scale * pose.size)
            Hamster.body(pose, in: hamster)
            // Its face is outside until both cheeks are in.
            if set.time < pops + 0.12 {
                hamster = moved(tower, to: pose)
                hamster.scaleBy(x: scale * pose.size, y: scale * pose.size)
            }
            Hamster.head(pose, in: hamster)
        }
    }

    /// The thirteenth stroke throws the hat out of the belfry. The clock can have it.
    private static func hat(_ set: StageSet, _ tower: GraphicsContext) {
        let way = set.progress(thirteenth, hatLands)
        guard way > 0 else { return }
        let from = CGPoint(x: -30, y: BellClock.bell.y)
        let place = from.mixed(with: CGPoint(x: 4, y: -BellClock.roof - 12), by: way)
        let arc = 4 * way * (1 - way)
        tower.picture(
            at: CGPoint(
                x: place.x - 150 * arc,
                y: place.y - 130 * arc - 90 * max(0, swing(set.time - burps, speed: 7, drag: 2.5))
            ), size: 74 * scale,
            angle: 0.18 + 4 * .pi * (way - 1) + 0.25 * swing(set.time - burps, speed: 13, drag: 3)
        ) { Hamster.hat.draw(in: $0) }
    }

    private static func pose(_ set: StageSet) -> Hamster.Pose {
        var pose = Hamster.Pose()
        pose.left = GrapeMeal.grapes(inLeft: true, at: set.time)
        pose.right = GrapeMeal.grapes(inLeft: false, at: set.time)
        switch set.time {
        case ..<arrives: comes(&pose, set)
        case ..<leaves: eats(&pose, set)
        case ..<bumps: goesHome(&pose, set)
        case ..<bumpsAgain: triesAgain(&pose, set)
        default: isStuck(&pose, set)
        }
        return pose
    }

    private static func comes(_ pose: inout Hamster.Pose, _ set: StageSet) {
        guard set.time >= walks else {
            pose.place.y = -BellClock.step * (1 - set.ease(stepsOut, walks))
            pose.gaze.x = set.time < stepsOut ? 0 : 1
            return
        }
        let step = set.time * 17
        pose.place.x = clockX + (homeX - clockX) * set.progress(walks, arrives)
        pose.place.y = -5 * abs(sin(step))
        pose.stride = step
        pose.angle = 0.06 * sin(step)
        pose.gaze = CGPoint(x: 1, y: 0.2)
    }

    private static func rest(_ side: CGFloat, _ pose: Hamster.Pose) -> CGPoint {
        CGPoint(x: side * (24 + 14 * pose.fullness), y: -44 + 22 * pose.fullness)
    }

    private static func eats(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let time = set.time
        // The cheeks need room.
        pose.place.x = homeX - 40 * pose.fullness
        pose.gaze = CGPoint(x: -0.8, y: -0.8)
        pose.mouth = pose.fullness < 0.3 ? .smile : .shut
        // From the panic on it gets worse.
        pose.worry =
            set.ease(GrapeMeal.stroke(5), GrapeMeal.stroke(9))
            * (1 - set.ease(GrapeMeal.midnight, GrapeMeal.midnight + 0.5))
        for bite in GrapeMeal.bites {
            let age = time - bite.eaten
            pose.sway.y += 0.6 * swing(age, speed: 15, drag: 5)
            pose.stretch -= 0.05 * swing(age, speed: 20, drag: 7)
            if age > 0.02, age < 0.3, time < GrapeMeal.stroke(4) { pose.eyes = .happy }
        }
        carries(&pose, set)
        enjoysTooLong(&pose, set, from: GrapeMeal.bites[2].eaten + 0.25, until: GrapeMeal.stroke(4) + 0.3)
        doesTricks(&pose, set)
        lastGrape(&pose, set)
    }

    /// The hands go to the stand and come back with a grape. The eyes follow it.
    private static func carries(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let time = set.time
        let reach = GrapeMeal.bites.map {
            set.ease($0.picked - 0.22, $0.picked) - set.ease($0.picked, $0.picked + 0.25)
        }
        pose.place.x += 26 * (reach.max() ?? 0)
        (pose.leftHand, pose.rightHand) = (rest(-1, pose), rest(1, pose))
        for (index, bite) in GrapeMeal.bites.enumerated() {
            let home = home(of: index, pose)
            let place = GrapeMeal.place(of: bite, from: home, at: time)
            if let place {
                pose.gaze = CGPoint(x: min(1, max(-1, place.x / 70)), y: min(1, max(-1, (place.y + 110) / 60)))
                if bite.eaten - time < 0.24 { pose.mouth = .open }
            }
            let hold = set.ease(bite.picked - 0.2, bite.picked) - set.ease(bite.carried, bite.carried + 0.2)
            guard hold > 0 else { continue }
            let held = time < bite.picked ? home : place ?? Hamster.mouth
            pose.rightHand = pose.rightHand.mixed(with: CGPoint(x: held.x + 8, y: held.y + 8), by: hold)
            if bite.isHeldByBoth {
                pose.leftHand = pose.leftHand.mixed(
                    with: CGPoint(x: held.x - 12, y: held.y + 8),
                    by: hold * set.ease(bite.picked + 0.2, bite.picked + 0.45))
            }
        }
    }

    /// The third grape was so good that it misses a stroke.
    private static func enjoysTooLong(
        _ pose: inout Hamster.Pose, _ set: StageSet, from start: Double, until end: Double
    ) {
        let bliss = set.ease(start, start + 0.2) - set.ease(end, end + 0.12)
        pose.angle += 0.09 * sin((set.time - start) * 6) * bliss
        pose.leftHand = pose.leftHand.mixed(with: CGPoint(x: -54, y: -92), by: bliss)
        pose.rightHand = pose.rightHand.mixed(with: CGPoint(x: 54, y: -92), by: bliss)
        if set.time > start, set.time < end { pose.eyes = .happy }
        if set.time >= end, set.time < GrapeMeal.stroke(5) + 0.1 {
            pose.eyes = .wide
            pose.place.y -= 26 * sin(.pi * set.progress(end, end + 0.25))
        }
    }

    private static func alarm(at place: CGPoint, _ set: StageSet, _ stage: GraphicsContext) {
        let age = set.time - GrapeMeal.stroke(4) - 0.3
        guard age > 0, age < 0.6 else { return }
        var mark = stage
        mark.translateBy(x: place.x + 74, y: -232 - 14 * StageSet.ease(0, 0.12, at: age))
        mark.rotate(by: .radians(0.2))
        mark.opacity = 1 - StageSet.ease(0.45, 0.6, at: age)
        mark.paint(.polygon([(-8, -42), (8, -42), (4, 0), (-4, 0)]), Paint.cranberry, outline: 2)
        mark.paint(.circle(0, 11, 6), Paint.cranberry, outline: 2)
    }

    /// From the sixth to the eleventh grape, each one is harder to get in than the last.
    private static func doesTricks(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let time = set.time
        let stroke = GrapeMeal.stroke
        for hit in [stroke(6), stroke(6) + 0.32] { pose.stretch -= 0.1 * swing(time - hit, speed: 18, drag: 9) }
        if abs(time - stroke(8)) < 0.2 {
            pose.eyes = .squeezed
            pose.rightHand.x += 2 * sin(time * 60)
            pose.rightHand.y += 2 * cos(time * 50)
        }
        // The grape at the bell comes back with a swing.
        let (cheekHit, lands) = (stroke(9) + 0.05, stroke(10) + 0.36)
        pose.sway.y += 0.9 * swing(time - cheekHit, speed: 17, drag: 5)
        pose.sway.x += 1.3 * swing(time - lands, speed: 12, drag: 3)
        pose.angle += 0.09 * swing(time - lands, speed: 12, drag: 3)
        if time > cheekHit + 0.1, time < lands + 0.2 {
            pose.eyes = .wide
            pose.place.x -= 3 * sin(time * 30) * set.progress(cheekHit, stroke(10))
        }
        if time > stroke(11), time < stroke(11) + 0.35 {
            pose.eyes = .squeezed
            pose.place.x += 1.6 * sin(time * 70)
            pose.place.y -= 9 * abs(sin((time - stroke(11)) * 18))
            pose.stretch -= 0.06 * set.ease(stroke(11), stroke(11) + 0.3)
        }
    }

    /// One more, and there is no room. The bell doesn't care.
    private static func lastGrape(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let (time, midnight) = (set.time, GrapeMeal.midnight)
        guard time > GrapeMeal.stroke(11) + 0.55 else { return }
        guard time > midnight else {
            pose.eyes = .wide
            pose.place.x += 1.4 * sin(time * 55) * set.ease(midnight - 1, midnight - 0.2)
            if time > midnight - 0.75, time < midnight - 0.4 { pose.gaze = CGPoint(x: -1, y: -0.7) }
            return
        }
        let age = time - midnight
        let gulp = time - GrapeMeal.bites[GrapeMeal.count - 1].eaten
        pose.eyes = gulp < 0 ? .wide : gulp < 0.2 ? .squeezed : .happy
        guard gulp > 0 else { return }
        pose.sway.x += 0.7 * swing(gulp, speed: 10, drag: 1.8)
        pose.sway.y += 1.1 * swing(gulp, speed: 14, drag: 3)
        pose.stretch -= 0.13 * swing(gulp, speed: 14, drag: 5)
        pose.gaze = .zero
        // Proud, with arms that no longer reach up.
        let cheer = set.ease(midnight + 0.55, midnight + 0.7) - set.ease(leaves - 0.15, leaves)
        let wave = 9 * sin(time * 20)
        pose.leftHand = pose.leftHand.mixed(with: CGPoint(x: -112, y: -158 - wave), by: cheer)
        pose.rightHand = pose.rightHand.mixed(with: CGPoint(x: 112, y: -158 + wave), by: cheer)
        pose.place.y -= 30 * abs(sin((age - 0.55) * 8)) * cheer
    }

    private static func goesHome(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let start = homeX - 40
        let step = set.time * 15
        let walk = set.ease(leaves, leaves + 0.1) - set.ease(turnsAround - 0.1, turnsAround)
        pose.place.x = start + (clockX - start) * set.ease(leaves, turnsAround)
        pose.size = 1 - (1 - depth) * set.ease(turnsAround, bumps)
        pose.place.y = -13 * abs(sin(step)) * walk - 18 * sin(.pi * set.progress(turnsAround, bumps))
        pose.stride = step
        pose.angle = 0.16 * sin(step) * walk
        pose.sway = CGPoint(x: -1.3 * sin(step - 0.9) * walk, y: 0.7 * sin(step * 2) * walk)
        pose.eyes = .happy
        pose.mouth = .shut
        (pose.leftHand, pose.rightHand) = (rest(-1, pose), rest(1, pose))
    }

    /// Against the door it is measured from the clock. It bounces off, looks at its cheeks and takes a run-up.
    private static func triesAgain(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let time = set.time
        pose.mouth = .shut
        pose.eyes = time < bumps + contact ? .squeezed : .wide
        pose.pinch = 1 - set.ease(bumps + contact - 0.03, bumps + contact)
        (pose.leftHand, pose.rightHand) = (rest(-1, pose), rest(1, pose))
        let back = set.progress(bumps + contact, bumps + contact + 0.35)
        let run = set.progress(runsUp, bumpsAgain)
        // One cheek, the other cheek, and it understands.
        pose.gaze.x =
            (2 * set.ease(bumps + 0.7, bumps + 0.77) - set.ease(bumps + 0.46, bumps + 0.53))
            * (1 - set.ease(runsUp - 0.1, runsUp))
        pose.place = CGPoint(
            x: time < bumps + contact ? 0 : clockX,
            y: -BellClock.step * (1 - back) - 34 * sin(.pi * back) + 14 * sin(.pi * min(1, run * 1.6))
                - 60 * sin(.pi * max(0, run - 0.4) / 0.6))
        pose.size =
            depth + (1 - depth)
            * (set.ease(bumps + contact, bumps + contact + 0.35) - set.ease(runsUp + 0.18, bumpsAgain))
        pose.stretch = 1 - 0.14 * sin(.pi * min(1, run * 2))
        pose.sway.y = 0.9 * swing(time - bumps, speed: 17, drag: 4) + 0.6 * sin(run * 6)
        pose.worry = set.ease(bumps, bumps + 0.4)
    }

    /// The body is in, the cheeks aren't. They follow one by one.
    private static func isStuck(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let age = set.time - bumpsAgain
        let isIn = set.ease(pops, pops + 0.16)
        let strain = set.ease(bumpsAgain + 0.1, firstCheek) * (1 - isIn)
        // Pressed together, it fills the doorway.
        pose.size = depth + (1 - depth) * isIn
        pose.leftSqueeze = set.ease(firstCheek, firstCheek + 0.1)
        let shove = pushedIn(set)
        pose.rightSqueeze = max(isIn, 0.24 * shove)
        let half = pose.leftSqueeze * (1 - isIn)
        pose.pinch = 1 - isIn
        pose.jamb = BellClock.doorWidth / 2 / (scale * pose.size)
        pose.place = CGPoint(x: 2.5 * sin(age * 62) * strain + 9 * half, y: -BellClock.step)
        pose.angle = 0.05 * sin(age * 21) * strain + 0.05 * half
        pose.mouth = .shut
        pose.eyes = set.time < firstCheek || (firstCheek + 0.35..<pops).contains(set.time) ? .squeezed : .wide
        pose.gaze.x = half
        pose.sway.y = 0.9 * swing(age, speed: 17, drag: 4) + 0.7 * swing(set.time - firstCheek, speed: 17, drag: 5)
        pose.press = strain * (1 - 0.6 * half) + 0.5 * max(0, swing(age, speed: 9, drag: 4))
        pose.worry = 1
        // The feet kick.
        if strain > 0.5 { pose.stride = age * 24 }
        (pose.leftHand, pose.rightHand) = (CGPoint(x: -34, y: -26), CGPoint(x: 34, y: -26))
        // The hands push the last cheek.
        pose.rightHand = pose.rightHand.mixed(with: CGPoint(x: 104 - 26 * shove + 3 * sin(age * 30), y: -84), by: half)
    }

    /// How many shoves the second cheek got. It gives in a little to each one and springs back a little.
    private static func pushedIn(_ set: StageSet) -> Double {
        shoves.reduce(0) { sum, shove in
            let age = set.time - shove
            return age > 0 ? sum + 1 - exp(-9 * age) * cos(16 * age) : sum
        }
    }

    // MARK: Text

    private static func scrolls(_ set: StageSet, _ stage: GraphicsContext) {
        var place = stage
        place.translateBy(x: scrollPlace.x, y: scrollPlace.y)
        // Mirrored back.
        if set.isMirrored { place.scaleBy(x: -1, y: 1) }
        Scroll(title: "Midnight in Spain", line: "One grape at every stroke: twelve lucky months.")
            .draw(open: set.ease(0.5, 0.9) - set.ease(3.3, 3.6), in: place)
        Scroll(title: "Twelve lucky months", line: "Safely stored. Do not open until next year.")
            .draw(open: set.ease(locks, locks + 0.5), in: place)
    }
}
