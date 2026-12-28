import MerryCore
import SwiftUI

/// In Spain people eat a grape at each stroke of midnight, for twelve lucky months. The hamster takes part, but keeps
/// all twelve in its cheeks. Then it wants to go home, and home has a door.
enum TwelveGrapesShow: SurpriseShow {
    static let stills = [
        (name: "twelve-grapes", time: 7.0), (name: "twelve-grapes-midnight", time: 13.8),
        (name: "twelve-grapes-door", time: 17.1),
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
    private static let leaves = 14.5
    private static let turnsAround = 15.2
    /// First it goes backwards, then with a run-up.
    private static let bumps = 15.4
    /// Until then the cheeks stick to the door frame.
    private static let bouncesOff = bumps + 0.2
    private static let runsUp = 15.95
    private static let bumpsAgain = 16.3
    /// One cheek gets in, and the other one has to follow.
    private static let firstCheek = 16.75
    /// Two shoves move the other one a little, the third one does it.
    private static let shoves = [17, 17.25]
    private static let pops = 17.5
    private static let cheeksAreIn = pops + 0.16
    /// The hat follows.
    private static let pulls = 18.2
    private static let slams = 18.55
    private static let isShut = slams + 0.09
    /// What went in arrives at the bell.
    private static let thirteenth = 19.4
    private static let hatLands = 20.35
    private static let peeks = 21.65
    private static let grabs = 22.35
    private static let locks = 22.75
    private static let isLocked = locks + 0.09
    /// Full, the clock gets up and leaves.
    private static let getsUp = 23.0
    private static let walksOff = 23.4
    private static let isGone = 25.0

    // MARK: Places, measured from the middle of the ground

    private static let clockX: CGFloat = -250
    private static let homeX: CGFloat = 75
    private static let standX: CGFloat = 262
    private static let plate: CGFloat = 78
    private static let scale: CGFloat = 1.15
    private static let hatSize = Hamster.hatSize * scale
    private static let grapeRadius: CGFloat = 13
    /// The size of the hamster when it stands at the door, farther back.
    private static let depth = 0.8
    /// Above the hamster.
    private static let scrollPlace = CGPoint(x: 170, y: -318)

    /// The rim of the bell, from where the hamster stands when the ninth grape gets there.
    static let bell: CGPoint = {
        let eaten = 8.0 / Double(GrapeMeal.count)
        return CGPoint(
            x: (clockX + BellClock.rim.x - standing(eaten)) / scale, y: BellClock.rim.y / scale)
    }()

    /// Where it eats. The cheeks need room.
    private static func standing(_ fullness: Double) -> CGFloat { homeX - 40 * fullness }

    /// If the edge of the screen is farther away, the clock sinks on the way.
    private static let longestWalk: CGFloat = 1000

    /// How dark it is behind the door.
    private static let shade = 0.14
    private static let textSize = 1.1

    /// On a low screen everything is smaller, so that the hat fits when the clock gets up.
    private static func fit(_ set: StageSet) -> CGFloat { min(1, set.size.height / 650) }

    // MARK: Sky

    /// They burst together, when the last grape is down.
    static let launches: [(time: Double, x: CGFloat, scale: Double)] = {
        let time = GrapeMeal.midnight + 0.4 - Fireworks.rise
        return [(time, 0.2, 0.9), (time, 0.52, 1.15), (time, 0.83, 0.95)]
    }()

    static func addSky(_ set: StageSet, to batch: inout SpriteBatch) {
        for (index, launch) in launches.enumerated() {
            let rocket = Fireworks.Rocket(x: launch.x, seed: set.seed + index, scale: launch.scale)
            Fireworks.add(rocket, age: set.time - launch.time, size: set.size, to: &batch)
        }
    }

    // MARK: Show

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        var stage = set.mirrored(context)
        let isDown = walkToTheEdge(set) > longestWalk ? set.ease(isGone - 0.6, isGone + 0.1) : 0
        stage.translateBy(
            x: set.size.width / 2, y: set.ground - 6 + 600 * (1 - set.ease(0, 0.8)) + 700 * isDown)
        stage.scaleBy(x: fit(set), y: fit(set))

        var foot = stage
        foot.translateBy(x: clockX, y: 0)
        let isUp = set.ease(getsUp, getsUp + 0.14)
        if isUp > 0 { walksOff(set, isUp, &foot) }
        let pose = pose(set)
        home(set, pose, stage, foot)
        impacts(set, stage, foot)
        sound(set, foot)
        alarm(at: pose.place, set, stage)
        scrolls(set, stage)
    }

    /// The clock, the hamster and what they put in front of each other. `foot` is the foot of the clock.
    private static func home(
        _ set: StageSet, _ pose: Hamster.Pose, _ stage: GraphicsContext, _ foot: GraphicsContext
    ) {
        let clock = clock(set)
        let tower = BellClock.frame(clock, foot)
        // The hat shoots out behind the roof and comes down on top of it.
        let hatRises = set.time < thirteenth + 0.45
        if hatRises { flyingHat(set, tower) }
        BellClock.draw(clock, isMirrored: set.isMirrored, in: tower)
        inTheDoorway(set, pose, clock, stage, tower)
        if !isAtTheDoor(set.time) { hamster(pose, set, stage) }
        if !hatRises { flyingHat(set, tower) }
    }

    private static func inTheDoorway(
        _ set: StageSet, _ pose: Hamster.Pose, _ clock: BellClock.Pose, _ stage: GraphicsContext,
        _ tower: GraphicsContext
    ) {
        // It stands in front of the open door, and behind the closed one.
        let isOutside = set.time > stepsOut && set.time < cheeksAreIn
        if isOutside { BellClock.door(clock, in: tower) }
        if isAtTheDoor(set.time) { atTheDoor(pose, set, tower) }
        looksOut(set, tower)
        // What it pulls in is behind the closing door.
        hatInTheDoorway(set, pose, tower)
        let isTaken = set.time > grabs
        if isTaken { plateAndArm(set, stage) }
        if !isOutside { BellClock.door(clock, in: tower) }
        if !isTaken { plateAndArm(set, stage) }
    }

    private static func plateAndArm(_ set: StageSet, _ stage: GraphicsContext) {
        guard set.time < isLocked else { return }
        stand(set, stage)
        if set.time > peeks + 0.25 { longArm(set, stage) }
    }

    private static func isAtTheDoor(_ time: Double) -> Bool {
        time < walks || time >= bumpsAgain || (bumps..<bouncesOff).contains(time)
    }

    private static func impacts(_ set: StageSet, _ stage: GraphicsContext, _ foot: GraphicsContext) {
        for side in [-1.0, 1] {
            let cheek = CGPoint(x: side * 92, y: -172)
            for hit in [bumps, bumpsAgain] {
                foot.impactStars(at: cheek, age: set.time - hit, count: 7, reach: 64)
            }
        }
        foot.impactStars(
            at: CGPoint(x: BellClock.rim.x + 14, y: BellClock.rim.y + 13), age: set.time - GrapeMeal.stroke(10),
            count: 14, reach: 130)
        stage.impactStars(
            at: CGPoint(x: standX - 66, y: -plate - 44), age: set.time - GrapeMeal.stroke(8), count: 6, reach: 44)
    }

    /// A swing that starts at once and dies down.
    private static func swing(_ age: Double, speed: Double, drag: Double) -> Double {
        age > 0 ? sin(age * speed) * exp(-age * drag) : 0
    }

    /// Goes from 0 to 1, at first too far, and quivers.
    static func spring(_ age: Double, speed: Double, drag: Double) -> Double {
        age > 0 ? 1 - exp(-age * drag) * cos(age * speed) : 0
    }

    // MARK: Clock

    /// It has feet like the one inside, and it leaves with everything. On a wide screen it sinks on the way.
    private static func walksOff(_ set: StageSet, _ isUp: Double, _ foot: inout GraphicsContext) {
        let height: CGFloat = 50 * isUp
        let way = set.progress(walksOff, isGone)
        let step = max(0, set.time - walksOff) * 14
        foot.translateBy(x: -min(longestWalk, walkToTheEdge(set)) * way * (0.35 + 0.65 * way), y: 0)
        for side in [-1.0, 1] {
            let lift = 16 * max(0, side * sin(step))
            let x = side * 58 - (way > 0 ? 20 * side * cos(step) : 0)
            foot.tube(.line([(side * 58, -height - 20), (x, -10 - lift)]), 30, Hamster.coat, edge: 34)
            var shoe = foot
            shoe.translateBy(x: x, y: -10 - lift)
            shoe.scaleBy(x: 2, y: 2)
            Hamster.foot(at: .zero, side, in: shoe)
        }
        foot.translateBy(x: 0, y: -height - 8 * abs(sin(step)))
        foot.rotate(by: .radians(0.07 * sin(step)))
    }

    private static func walkToTheEdge(_ set: StageSet) -> CGFloat { set.size.width / 2 / fit(set) + clockX + 260 }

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
            set.ease(opens, opens + 0.25) - set.progress(slams, isShut)
            + set.ease(peeks, peeks + 0.2) - set.progress(locks, isLocked)
        for bump in [bumps, bumpsAgain, firstCheek] + shoves {
            pose.lean += 0.02 * swing(time - bump, speed: 30, drag: 6)
            pose.stretch -= 0.02 * swing(time - bump, speed: 26, drag: 7)
        }
        if time > bumpsAgain, time < pops { pose.lean += 0.008 * sin(time * 40) }
        swallow(&pose, set)
        for jolt in [slams, hatLands, locks] {
            pose.stretch -= 0.05 * swing(time - jolt, speed: 22, drag: 6)
        }
        return pose
    }

    /// What went in climbs up inside the walls, rings the bell and comes out again in part.
    private static func swallow(_ pose: inout BellClock.Pose, _ set: StageSet) {
        // In the end the clock has cheeks of its own, which breathe.
        let settles = set.ease(thirteenth + 0.1, thirteenth + 0.5)
        // It stops behind the dial, and the clock tries to hold it.
        let climbs = set.ease(slams + 0.05, slams + 0.4)
        let holds = climbs * (1 - set.progress(thirteenth - 0.04, thirteenth))
        pose.bulgeHeight = settles > 0 ? 110 : 90 + 170 * climbs
        pose.lean += 0.004 * holds * sin(set.time * 55)
        pose.bulge =
            66 * (0.12 * pushedIn(set) + 0.38 * set.ease(pops, cheeksAreIn) + 0.5 * set.ease(slams, slams + 0.1))
            * (1 - set.ease(thirteenth - 0.06, thirteenth + 0.1))
            + (50 + 22 * set.ease(locks - 0.06, locks + 0.1) + 6 * sin(set.time * 3) + 34
                * swing(set.time - locks, speed: 13, drag: 3)) * settles
        pose.lean += 0.05 * swing(set.time - pops, speed: 11, drag: 2.6)
        if set.time > thirteenth {
            pose.toss = 34 * sin(.pi * set.progress(thirteenth, thirteenth + 0.34))
            pose.swing = 0.8 * swing(set.time - thirteenth, speed: 9, drag: 1.7)
        }
    }

    /// The rings around the bell and the number of the stroke.
    private static func sound(_ set: StageSet, _ foot: GraphicsContext) {
        let count = GrapeMeal.strokes(at: set.time)
        guard count > 0 else { return }
        let isThirteenth = set.time >= thirteenth
        let isLast = count == GrapeMeal.count
        let age = set.time - (isThirteenth ? thirteenth : GrapeMeal.stroke(count))
        let life = isLast ? 1.1 : 0.7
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
        let size = spring(age, speed: 16, drag: 9) * (isLast ? 1.3 : 1)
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

    private static func stand(_ set: StageSet, _ context: GraphicsContext) {
        var stage = context
        let pull = set.progress(grabs, locks)
        // It flies through the door, and it only fits on edge.
        let way = pull * pull
        stage.translateBy(x: (clockX - standX) * way, y: -90 * sin(.pi * way) * (1 - way) - 45 * way)
        stage.translateBy(x: standX, y: 0)
        stage.rotate(by: .radians(-1.1 * way))
        stage.scaleBy(x: 1 - 0.45 * way, y: 1 - 0.45 * way)
        // A cheek knocked against it.
        stage.rotate(by: .radians(0.13 * swing(set.time - GrapeMeal.stroke(8), speed: 13, drag: 4)))
        stage.translateBy(x: -standX, y: 0)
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
        var context = context
        context.translateBy(x: place.x, y: place.y)
        context.scaleBy(x: 0.95, y: 1.1)
        context.tube(.line([(0, -radius), (radius * 0.2, -radius * 1.3)]), 2, Paint.cocoa, edge: 4)
        context.ball(0, 0, radius, Hamster.grape, outline: 1.7)
        context.gloss(.oval(-radius * 0.35, -radius * 0.42, radius * 0.55, radius * 0.36), 0.8)
        context.fill(
            .oval(radius * 0.25, radius * 0.45, radius * 0.9, radius * 0.5), with: .color(.white.opacity(0.22)))
    }

    /// A long arm comes out of the dark, feels its way and takes the plate as well.
    private static func longArm(_ set: StageSet, _ stage: GraphicsContext) {
        let pull = set.progress(grabs, locks)
        let reach = 0.55 * set.ease(peeks + 0.25, peeks + 0.4) + 0.45 * set.ease(grabs - 0.15, grabs) - pull * pull
        let start = CGPoint(x: clockX + 26, y: -66)
        let pat = 9 * sin(set.progress(peeks + 0.4, grabs - 0.15) * 2 * .pi)
        let hand = start.mixed(with: CGPoint(x: standX - 84, y: -plate - pat), by: reach)
        let bend = CGPoint(x: (start.x + hand.x) / 2, y: start.y - 44 * reach)
        let arm = Hamster.sleeve(from: start, over: bend, to: hand)
        // In the shade up to the door frame.
        let sill = clockX + BellClock.doorWidth / 2
        for (x, coat) in [(sill - 200, Hamster.coat.mix(with: BellClock.dark, by: shade)), (sill, Hamster.coat)] {
            var part = stage
            part.clip(to: .box(x, -300, x < sill ? 200 : 600, 320))
            part.paint(arm, coat, outline: 1.8)
        }
        Hamster.hand(at: hand, in: stage)
    }

    /// Is anybody watching?
    private static func looksOut(_ set: StageSet, _ tower: GraphicsContext) {
        guard set.time > peeks, set.time < isLocked else { return }
        var pose = Hamster.Pose()
        (pose.left, pose.right) = (5, 5)
        pose.hasHat = false
        pose.gaze.x = 2 * set.ease(peeks + 0.2, peeks + 0.27) - 1
        pose.eyes = set.time < grabs ? .wide : .happy
        pose.mouth = .shut
        pose.leftSqueeze = 0.35
        pose.rightSqueeze = 0.35
        // It is out for the plate.
        pose.hasRightArm = set.time < peeks + 0.25
        var room = tower
        room.clip(to: BellClock.doorway)
        room.translateBy(x: 0, y: -BellClock.step)
        room.scaleBy(x: 1.05, y: 1.05)
        var shadow = room
        shadow.opacity = 1 - shade
        shadow.drawLayer { Hamster.draw(pose, in: $0) }
        // The eyes shine in the dark.
        Hamster.eyes(pose, in: room)
    }

    // MARK: Hamster

    private static func hamster(_ pose: Hamster.Pose, _ set: StageSet, _ context: GraphicsContext) {
        let hamster = placed(pose, in: context)
        Hamster.draw(pose, in: hamster)
        for (index, bite) in GrapeMeal.bites.enumerated() {
            guard let place = GrapeMeal.place(of: bite, from: home(of: index, pose), at: set.time) else { continue }
            grape(at: place, radius: grapeRadius, in: hamster)
            // The fingers are in front of what they hold.
            if set.time < bite.carried { Hamster.hand(at: CGPoint(x: place.x + 5, y: place.y + 9), in: hamster) }
        }
    }

    private static func placed(_ pose: Hamster.Pose, in context: GraphicsContext) -> GraphicsContext {
        var hamster = context
        hamster.translateBy(x: pose.place.x, y: pose.place.y)
        hamster.rotate(by: .radians(pose.angle))
        hamster.scaleBy(x: scale * pose.size * (2 - pose.stretch), y: scale * pose.size * pose.stretch)
        return hamster
    }

    /// The place of a grape on the stand, as the hamster sees it.
    private static func home(of index: Int, _ pose: Hamster.Pose) -> CGPoint {
        CGPoint(x: (pile[index].x - pose.place.x) / scale, y: (pile[index].y - pose.place.y) / scale)
    }

    /// `tower` is the clock. The body fits through its door, the head only at first.
    private static func atTheDoor(_ pose: Hamster.Pose, _ set: StageSet, _ tower: GraphicsContext) {
        guard set.time > opens, set.time < isShut else { return }
        var room = tower
        room.clip(to: BellClock.doorway)
        let stepsThrough = (stepsOut..<walks).contains(set.time)
        // Its face is outside until both cheeks are in.
        let isFaceInside = set.time < stepsOut || set.time >= cheeksAreIn
        Hamster.body(pose, in: placed(pose, in: stepsThrough ? tower : room))
        Hamster.head(pose, in: placed(pose, in: isFaceInside ? room : tower))
    }

    /// The hat catches on the arch, and a paw pulls it in.
    private static func hatInTheDoorway(_ set: StageSet, _ pose: Hamster.Pose, _ tower: GraphicsContext) {
        guard set.time > pops, set.time < isShut else { return }
        let tugs = set.progress(pulls - 0.2, pulls)
        let tilt = 0.05 + 0.07 * set.ease(pops, pops + 0.12) + 0.12 * sin(tugs * 4 * .pi)
        // It comes off as it sat on the head.
        tower.picture(at: hatAtTheDoor(set), size: hatSize * pose.size, angle: tilt) { Hamster.hat.draw(in: $0) }
        if set.time > pulls - 0.3 { Hamster.hand(at: pawOnTheHat(set), in: tower) }
    }

    /// The thirteenth stroke throws it out of the belfry, and it lands on the roof.
    private static func flyingHat(_ set: StageSet, _ tower: GraphicsContext) {
        let way = set.progress(thirteenth + 0.12, hatLands)
        guard way > 0 else { return }
        let from = CGPoint(x: -10, y: -BellClock.roof + 40)
        let place = from.mixed(with: CGPoint(x: 4, y: -BellClock.roof - 12), by: way)
        let arc = 4 * way * (1 - way)
        let hop = max(0, swing(set.time - locks, speed: 7, drag: 2.5))
        tower.picture(
            at: CGPoint(x: place.x - 40 * arc, y: place.y - 150 * arc - 70 * hop), size: hatSize,
            angle: 0.18 + 4 * .pi * (way - 1) + 0.25 * swing(set.time - locks, speed: 13, drag: 3)
        ) { Hamster.hat.draw(in: $0) }
    }

    private static func pawOnTheHat(_ set: StageSet) -> CGPoint {
        let hat = hatAtTheDoor(set)
        return CGPoint(x: hat.x - 12, y: hat.y + 16)
    }

    /// From the head up to the arch, and later down in front of the chest.
    private static func hatAtTheDoor(_ set: StageSet) -> CGPoint {
        let arch = CGPoint(x: -36, y: -208)
        let up = CGPoint(x: 15, y: -167).mixed(with: arch, by: set.ease(pops, pops + 0.12))
        return up.mixed(with: CGPoint(x: -14, y: -66), by: set.ease(pulls, pulls + 0.16))
    }

    private static func pose(_ set: StageSet) -> Hamster.Pose {
        var pose = Hamster.Pose()
        pose.left = GrapeMeal.grapes(inLeft: true, at: set.time)
        pose.right = GrapeMeal.grapes(inLeft: false, at: set.time)
        (pose.leftHand, pose.rightHand) = (rest(-1, pose), rest(1, pose))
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
            let isOut = set.ease(stepsOut, walks)
            pose.place.y = -BellClock.step * (1 - isOut)
            pose.size = (0.86 + (scale - 0.86) * isOut) / scale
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
        pose.place.x = standing(pose.fullness)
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
        enjoysTooLong(&pose, set)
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
        for (index, bite) in GrapeMeal.bites.enumerated() {
            let home = home(of: index, pose)
            let place = GrapeMeal.place(of: bite, from: home, at: time)
            if let place {
                pose.gaze = CGPoint(x: min(1, max(-1, place.x / 70)), y: min(1, max(-1, (place.y + 110) / 60)))
                if bite.eaten - time < 0.24 { pose.mouth = .open }
            }
            let hold = set.ease(bite.picked - 0.2, bite.picked) - set.ease(bite.carried, bite.carried + 0.2)
            // No hand touches a grape that isn't carried.
            guard hold > 0, bite.carried != bite.picked else { continue }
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
    private static func enjoysTooLong(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let (start, end) = (GrapeMeal.bites[2].eaten + 0.25, GrapeMeal.wakesUp)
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
        let age = set.time - GrapeMeal.wakesUp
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
        pose.stretch -= 0.1 * swing(time - stroke(6), speed: 18, drag: 9)
        // It balances the grape on its hat.
        if time > stroke(6), time < stroke(6) + GrapeMeal.balance {
            pose.eyes = .wide
            pose.angle += 0.035 * sin((time - stroke(6)) * 24)
        }
        // It swings around, and a cheek hits the stand.
        let knock = set.ease(stroke(8) - 0.26, stroke(8)) - set.ease(stroke(8), stroke(8) + 0.3)
        pose.place.x +=
            34 * knock - 16 * set.ease(stroke(8) - 0.4, stroke(8) - 0.26) * (1 - set.ease(stroke(8) - 0.26, stroke(8)))
        pose.angle += 0.12 * knock
        pose.sway.x += 1.2 * swing(time - stroke(8), speed: 14, drag: 4)
        // The grape at the bell comes back with a swing.
        let (cheekHit, lands) = (GrapeMeal.leavesCheek, GrapeMeal.comesBack)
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
        let gulp = time - GrapeMeal.bites[GrapeMeal.count - 1].eaten
        pose.eyes = gulp < 0 ? .wide : gulp < 0.2 ? .squeezed : .happy
        guard gulp > 0 else { return }
        pose.sway.x += 0.7 * swing(gulp, speed: 10, drag: 1.8)
        pose.sway.y += 1.1 * swing(gulp, speed: 9, drag: 5)
        pose.stretch -= 0.11 * swing(gulp, speed: 9, drag: 7)
        pose.gaze = .zero
        // Proud, with arms that no longer reach up.
        let cheer = set.ease(midnight + 0.55, midnight + 0.7) - set.ease(leaves - 0.15, leaves)
        let wave = 9 * sin(time * 11)
        pose.leftHand = pose.leftHand.mixed(with: CGPoint(x: -76, y: -98 - wave), by: cheer)
        pose.rightHand = pose.rightHand.mixed(with: CGPoint(x: 76, y: -98 + wave), by: cheer)
        // One big jump, because its bright belly would flash with many small ones.
        pose.place.y -= 48 * sin(.pi * set.progress(midnight + 0.6, leaves - 0.1))
    }

    private static func goesHome(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let start = standing(1)
        let step = (set.time - leaves) * 9.5
        let walk = set.ease(leaves, leaves + 0.1) - set.ease(turnsAround - 0.1, turnsAround)
        pose.place.x = start + (clockX - start) * set.ease(leaves, turnsAround)
        pose.size = 1 - (1 - depth) * set.ease(turnsAround, bumps)
        pose.place.y =
            -13 * abs(sin(step)) * walk - 18 * sin(.pi * set.progress(turnsAround, bumps))
            - BellClock.step * set.progress(turnsAround, bumps)
        pose.stride = step
        pose.angle = 0.16 * sin(step) * walk
        pose.sway = CGPoint(x: -1.3 * sin(step - 0.9) * walk, y: 0.7 * sin(step * 2) * walk)
        pose.eyes = .happy
        pose.mouth = .shut
    }

    /// Against the door it is measured from the clock. It bounces off, looks at its cheeks and takes a run-up.
    private static func triesAgain(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let time = set.time
        pose.mouth = .shut
        pose.eyes = time < bouncesOff ? .squeezed : .wide
        pose.pinch = 1 - set.ease(bouncesOff - 0.03, bouncesOff)
        let back = set.progress(bouncesOff, bouncesOff + 0.35)
        let run = set.progress(runsUp, bumpsAgain)
        // One cheek, the other cheek, and it understands.
        pose.gaze.x =
            (2 * set.ease(bumps + 0.42, bumps + 0.48) - set.ease(bumps + 0.26, bumps + 0.32))
            * (1 - set.ease(runsUp - 0.1, runsUp))
        pose.place = CGPoint(
            x: time < bouncesOff ? 0 : clockX,
            y: -BellClock.step * (1 - back + run) - 34 * sin(.pi * back) + 14 * sin(.pi * min(1, run * 1.6))
                - 60 * sin(.pi * max(0, run - 0.4) / 0.6))
        pose.size =
            depth + (1 - depth)
            * (set.ease(bouncesOff, bouncesOff + 0.35) - set.ease(runsUp + 0.18, bumpsAgain))
        pose.stretch = 1 - 0.14 * sin(.pi * min(1, run * 2))
        pose.sway.y = 0.9 * swing(time - bumps, speed: 17, drag: 4) + 0.6 * sin(run * 6)
        pose.worry = set.ease(bumps, bumps + 0.4)
    }

    /// The body is in, the cheeks aren't. They follow one by one.
    private static func isStuck(_ pose: inout Hamster.Pose, _ set: StageSet) {
        let age = set.time - bumpsAgain
        let isIn = set.ease(pops, pops + 0.22)
        let strain = set.ease(bumpsAgain + 0.1, firstCheek) * (1 - isIn)
        // Pressed together, it fills the doorway.
        pose.size = depth + (1 - depth) * isIn
        pose.leftSqueeze = set.ease(firstCheek, firstCheek + 0.1)
        let shove = pushedIn(set)
        pose.rightSqueeze = max(isIn, 0.24 * shove)
        let half = pose.leftSqueeze * (1 - isIn)
        pose.hasHat = set.time <= pops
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
        // A paw gets the hat.
        let paw = pawOnTheHat(set)
        pose.leftHand = pose.leftHand.mixed(
            with: CGPoint(x: paw.x / scale, y: (paw.y + BellClock.step) / scale),
            by: set.ease(pulls - 0.42, pulls - 0.3))
        if set.time > pulls + 0.16 { pose.eyes = .happy }
    }

    /// How many shoves the second cheek got. It gives in a little to each one and springs back a little.
    private static func pushedIn(_ set: StageSet) -> Double {
        shoves.reduce(0) { $0 + spring(set.time - $1, speed: 16, drag: 9) }
    }

    // MARK: Text

    private static func scrolls(_ set: StageSet, _ stage: GraphicsContext) {
        var place = stage
        place.translateBy(x: scrollPlace.x, y: scrollPlace.y)
        // Mirrored back.
        place.scaleBy(x: set.isMirrored ? -textSize : textSize, y: textSize)
        Scroll(title: "Midnight in Spain", line: "One grape per stroke, for twelve lucky months.")
            .draw(open: set.ease(0.5, 0.9) - set.ease(3.3, 3.6), in: place)
        Scroll(title: "Twelve lucky months", line: "Safely stored until next year.")
            .draw(open: set.ease(hatLands - 0.1, hatLands + 0.3) - set.ease(peeks - 0.2, peeks + 0.05), in: place)
    }
}
