import MerryCore
import SwiftUI

/// The butler wipes his shoes on the tiger rug. The rug trips him, gets up, takes over his tray and his bow tie, and
/// wipes its paws on him. When it comes back for more, he trips it the way a rug does.
enum TigersTurnShow: SurpriseShow {
    static let stills = [
        (name: "tigers-turn", time: 9.0), (name: "tigers-turn-doormat", time: 10.5),
        (name: "tigers-turn-ride", time: 18.3),
    ]

    static func emblem(_ box: GraphicsContext) {
        var head = box
        head.translateBy(x: 32, y: 27)
        head.scaleBy(x: 0.52, y: 0.52)
        TigerRug.head(TigerRug.Pose(eyes: .dozing), head)
        var bow = box
        bow.translateBy(x: 32, y: 53)
        bow.scaleBy(x: 1.2, y: 1.2)
        Butler.bow(in: bow)
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        // The origin is on the floor in the middle.
        var stage = set.mirrored(context)
        stage.translateBy(x: set.size.width / 2, y: set.ground - 28)
        stage.scaleBy(x: scale(set), y: scale(set))
        let butler = butler(set)
        let isUp = set.time >= standsUp && set.time < lands
        if !isUp { drawRug(set, stage) }
        // While it stands on him it is in front, and later his head has to show.
        if isUp, set.time >= showsOff { drawTiger(set, stage) }
        drawButler(butler, set, stage)
        if set.time >= leaves - 0.3 {
            // The head pushes itself under him.
            TigerRug.drawHead(rug(set), in: afterTheFlight(set, stage))
            slippedBow(set, stage)
        }
        if isUp, set.time < showsOff { drawTiger(set, stage) }
        bowTie(set, stage)
        tray(set, stage)
        tigersGlass(set, stage)
        stage.impactStars(at: CGPoint(x: tripsAt, y: -12), age: set.time - trips, count: 7, reach: 50)
        speedLines(set, stage)
        stage.impactStars(
            at: CGPoint(x: bed + 130, y: -30), age: set.time - trips - Butler.fallTime, count: 9, reach: 60)
        stage.impactStars(at: CGPoint(x: bed + 150, y: -70), age: set.time - takesOff + 0.05, count: 9, reach: 60)
        stage.impactStars(at: CGPoint(x: flat + 40, y: -40), age: set.time - lands, count: 13, reach: 170)
        dust(over: CGRect(x: home + TigerRug.heel - 145, y: -400, width: 300, height: 455), since: standsUp, set, stage)
        for side in [-1.0, 0, 1] {
            let area = CGRect(x: flat - 60 + side * 235, y: -34, width: 120, height: 50)
            dust(over: area, since: lands + 0.13, set, stage)
        }
        crumbs(at: CGPoint(x: home, y: -14), from: wipes, until: goesOn, set, stage)
        crumbs(at: CGPoint(x: onHisBack - 15, y: -56), from: tramples, until: stepsDown, set, stage)
    }

    private static func scale(_ set: StageSet) -> CGFloat { set.scale(toFit: 1130, atMost: 1.2) }

    // MARK: Moments

    /// He reaches the rug and wipes his shoes.
    private static let wipes = 2.2
    /// The rug doesn't like it.
    private static let minds = 2.95
    private static let goesOn = 3.5
    /// The rug pulls itself out from under his feet.
    private static let trips = 4.1
    private static let peels = 4.8
    /// He sees what he has done.
    private static let comesRound = 5.3
    private static let standsUp = 5.9
    private static let catches = 6.6
    private static let dresses = 7.2
    private static let setsOff = 7.75
    /// The tiger wipes its paws on him.
    private static let tramples = 9.15
    private static let stepsDown = 10.5
    private static let showsOff = 11.3
    private static let turns = 11.95
    /// It comes back for more.
    private static let returns = 12.5
    /// It stumbles over his head, and then it flies.
    private static let revenge = 13.25
    private static let takesOff = 13.41
    private static let lands = 14.15
    /// His foot catches the tray.
    private static let saves = 15.05
    /// His free hand has the second glass.
    private static let grabs = saves + 0.22
    private static let sips = 15.75
    /// He drinks after the tiger.
    private static let follows = 17.1
    /// The rug tosses him into the air, and he comes down on its back.
    private static let leaves = 18.0
    private static let boards = 18.6

    // MARK: Places, from the middle

    /// The rug at the start, and where the butler comes to lie.
    private static let home: CGFloat = -195
    /// Where he wipes his shoes, and where the rug trips him.
    private static let doormat = home + 15
    private static let tripsAt = home + 85
    private static let bed: CGFloat = 105
    private static let onHisBack: CGFloat = 150
    private static let stageRight: CGFloat = 385
    /// Where the tiger is when his head gets in its way.
    private static let stumbles: CGFloat = bed + 248
    /// The rug at the end, after a somersault.
    private static let flat: CGFloat = -230
    /// Where he lies on the rug, from its middle.
    private static let aboard: CGFloat = -86

    /// How far the rug has crawled, first under him and then off with him.
    private static func ride(_ set: StageSet) -> CGFloat {
        let out = set.size.width / 2 / scale(set) + 330 - flat
        return slips * set.ease(leaves - 0.3, leaves) + (meets - slips) * set.ease(leaves + 0.1, boards)
            + (out - meets) * pow(set.progress(boards + 0.4, set.duration), 1.4)
    }

    /// First its head slips under his legs.
    private static let slips: CGFloat = 105
    /// How far it has to go until he lies on it.
    private static let meets = bed - flat - aboard

    /// Where a foot is that wipes itself off. It scrapes back over the ground, and comes forward through the air.
    private static func scrape(_ age: Double, _ set: StageSet, until end: Double) -> CGPoint {
        let cycle = (age * scrubbing / (2 * .pi)).truncatingRemainder(dividingBy: 1)
        let amount = min(1, age / 0.1) * (1 - set.ease(end - 0.15, end))
        let air = max(0, (cycle - grounded) / (1 - grounded))
        let x =
            cycle < grounded ? 44 - 88 * StageSet.smooth(cycle / grounded) : -44 + 88 * StageSet.smooth(air)
        return CGPoint(x: x * amount, y: -22 * sin(.pi * air) * amount)
    }

    /// How fast shoes and paws go back and forth.
    private static let scrubbing = 14.0
    /// How much of the time the sole is on the ground.
    private static let grounded = 0.55
    /// When it is the turn of the other foot: in the second round, while the first one is right below the hip.
    private static let changesFeet = (1 + grounded / 2) * 2 * .pi / scrubbing

    // MARK: The butler

    private static func butler(_ set: StageSet) -> Butler.Pose {
        var pose = Butler.Pose()
        pose.mess = set.time < trips ? 0 : set.time < trips + Butler.fallTime ? 1 : 2
        pose.hasBow = set.time < trips
        switch set.time {
        case ..<wipes: go(&pose, set, from: -set.size.width / 2 / scale(set) - 140, to: doormat, 0.3, wipes)
        case ..<goesOn: wipe(&pose, set)
        case ..<trips: go(&pose, set, from: doormat, to: tripsAt, goesOn, trips)
        default: lie(&pose, set)
        }
        return pose
    }

    private static func go(
        _ pose: inout Butler.Pose, _ set: StageSet, from: CGFloat, to: CGFloat, _ start: Double, _ end: Double
    ) {
        pose.place.x = from + (to - from) * set.progress(start, end)
        let amount = set.ease(start, start + 0.12) * (1 - set.ease(end - 0.1, end))
        pose.walk(stride: min(66, max(34, (to - from) / (end - start) / 13)), lift: 20, amount: amount)
        pose.flap = 0.12 + 0.08 * sin(pose.place.x / 27)
        (pose.lean, pose.nod) = (-0.05, -0.1)
        pose.nearHand.y += 3 * sin(pose.place.x / 27)
    }

    /// One shoe after the other, and with his nose in the air.
    private static func wipe(_ pose: inout Butler.Pose, _ set: StageSet) {
        let age = set.time - wipes
        let amount = set.ease(wipes, wipes + 0.15) * (1 - set.ease(goesOn - 0.15, goesOn))
        pose.place.x = doormat
        let scrub = scrape(age, set, until: goesOn)
        if age < changesFeet {
            pose.nearFoot = pose.nearFoot.moved(by: scrub)
        } else {
            pose.farFoot = pose.farFoot.moved(by: scrub)
        }
        (pose.lean, pose.nod) = (-0.05 - 0.05 * amount, -0.1 - 0.12 * amount)
        pose.place.y = -3 * abs(sin(age * scrubbing)) * amount
        pose.flap = 0.14 + 0.1 * sin(age * scrubbing) * amount
    }

    /// He falls flat on his face, and then he is the rug.
    private static func lie(_ pose: inout Butler.Pose, _ set: StageSet) {
        let time = set.time
        let fall = set.ease(trips, trips + Butler.fallTime)
        pose.place.x = tripsAt + (bed - tripsAt) * (1 - pow(1 - set.progress(trips, trips + 1), 2))
        pose.place.y = -Butler.fallHeight * sin(.pi * set.progress(trips, trips + Butler.fallTime))
        let kicking = 16 * sin((time - trips) * 15) * (1 - set.ease(trips + 0.7, trips + 1.1))
        pose.fall(fall, kicking: kicking)
        pose.farHand = Butler.behindTheBack.mixed(with: CGPoint(x: 14, y: -170), by: fall)
        pose.nearHand = Butler.carrying.mixed(with: CGPoint(x: 26, y: -160), by: fall)
        pose.flap = 0.8 * fall * (1 - set.ease(trips + 0.5, trips + 0.9))
        (pose.mood, pose.gaze) = look(set)

        weigh(&pose, set)

        // His head comes up at the right moment.
        let up = set.ease(revenge - 0.22, revenge - 0.05) - set.ease(revenge + 0.35, revenge + 0.65)
        pose.angle -= 0.3 * up
        pose.place.y -= 26 * up
        pose.nod -= 0.15 * up

        // He raises his head while he has an idea.
        pose.nod -= 0.22 * (set.ease(turns + 0.1, turns + 0.3) - set.ease(revenge - 0.3, revenge - 0.15))

        // The leg catches the tray, as the tail of the rug once did.
        let raise = set.ease(saves - 0.65, saves - 0.15)
        pose.nearFoot = pose.nearFoot.mixed(with: CGPoint(x: -112, y: 16), by: raise)
        pose.nearShoe = -2.2 * raise
        // His free hand catches the second glass, and he raises it to the tiger.
        let drinks = drinking(set)
        pose.nod -= 0.2 * drinks
        let raised = CGPoint(x: -90 - 14 * toast(set), y: -132)
        pose.farHand = pose.farHand.mixed(with: raised, by: set.ease(saves - 0.3, saves))
            .mixed(with: pose.sipping(reach: Drinks.rim - Drinks.grip, tilt: -sip), by: drinks)

        // The head of the rug tosses him up, and he lands on its back.
        let air = set.progress(leaves, boards)
        pose.place.y -= 40 * set.ease(leaves - 0.05, leaves + 0.2) + 120 * sin(.pi * air)
        pose.place.y -= 12 * sin(.pi * set.progress(boards, boards + 0.2))
        pose.angle += 0.3 * sin(2 * .pi * air)
        pose.place.x += max(0, ride(set) - meets)
    }

    /// How far his glass is tilted while he drinks.
    private static let sip = 1.3

    private static func drinking(_ set: StageSet) -> Double {
        set.ease(follows - 0.12, follows) - set.ease(follows + 0.5, follows + 0.68)
    }

    /// Before they drink, they raise their glasses to each other.
    private static func toast(_ set: StageSet) -> Double { sin(.pi * set.progress(sips - 0.5, sips - 0.05)) }

    /// The tiger on his back presses him down with every wipe, and with a last step on his head.
    private static func weigh(_ pose: inout Butler.Pose, _ set: StageSet) {
        let time = set.time
        let pressed = set.ease(tramples - 0.4, tramples - 0.2) - set.ease(stepsDown + 0.3, stepsDown + 0.6)
        let wiped = sin((time - tramples) * scrubbing)
        pose.nod += (0.18 + 0.16 * wiped) * pressed
        pose.nearHand.y += 14 * wiped * pressed
        pose.farHand.y -= 14 * wiped * pressed
        pose.hip -= (4 + 3 * abs(wiped)) * pressed
        // His legs kick up.
        pose.nearFoot.x -= (18 + 22 * wiped) * pressed
        pose.farFoot.x -= (18 - 22 * wiped) * pressed
        pose.nod += 0.4 * sin(.pi * set.progress(stepsDown + 0.15, stepsDown + 0.5))
    }

    private static func drawButler(_ pose: Butler.Pose, _ set: StageSet, _ stage: GraphicsContext) {
        // Every wipe presses him flat, and the step on his head as well.
        let age = set.time - tramples
        let wiped = age > 0 && set.time < stepsDown ? max(0, sin(age * scrubbing)) : 0
        let stepped = sin(.pi * set.progress(stepsDown + 0.12, stepsDown + 0.5))
        let flat = 0.28 * wiped + 0.3 * stepped
        var context = stage
        context.translateBy(x: pose.place.x, y: 0)
        context.scaleBy(x: 1 + 0.25 * flat, y: 1 - flat)
        context.translateBy(x: -pose.place.x, y: 0)
        Butler.draw(pose, in: context)
        guard set.time >= grabs else { return }
        // In front of his face, while the arm is behind it.
        let hand = pose.onStage(pose.farHand)
        var glass = context
        glass.translateBy(x: hand.x, y: hand.y)
        glass.rotate(by: .radians(-sip * drinking(set)))
        glass.translateBy(x: 0, y: Drinks.grip)
        Drinks.glass(full: 1 - set.ease(follows, follows + 0.5), in: glass)
    }

    private static func look(_ set: StageSet) -> (Butler.Mood, CGPoint) {
        switch set.time {
        case ..<comesRound: (.shocked, CGPoint(x: 0.4, y: -0.8))
        case ..<standsUp: (.careful, CGPoint(x: -1, y: -0.2))
        case ..<catches: (.shocked, CGPoint(x: -1, y: -0.4))
        case ..<(tramples - 0.5): (.careful, CGPoint(x: -1, y: -0.5))
        case ..<(stepsDown + 0.4): (.shocked, CGPoint(x: 0, y: -1))
        case ..<(turns - 0.35): (.asleep, .zero)
        // He has an idea.
        case ..<(turns + 0.15): (.careful, CGPoint(x: 1, y: -0.3))
        case ..<(returns + 0.15): (.sly, CGPoint(x: -0.1, y: 0.3))
        case ..<(revenge - 0.1): (.sly, CGPoint(x: 1, y: 0))
        case ..<(saves - 0.6): (.relieved, .zero)
        case ..<(saves + 0.3): (.careful, CGPoint(x: -0.2, y: -1))
        case ..<(follows - 0.1): (.careful, CGPoint(x: -1, y: 0))
        case leaves..<(boards + 0.1): (.shocked, CGPoint(x: 0, y: 0.8))
        default: (.relieved, .zero)
        }
    }

    // MARK: The rug

    private static func rug(_ set: StageSet) -> TigerRug.Pose {
        let time = set.time
        var pose = TigerRug.Pose(time: time)
        if time >= lands {
            pose.squash = exp((lands - time) * 5) * cos((time - lands) * 20)
            let gulps = sips + 0.8
            pose.eyes = time < saves ? .crossed : time < gulps ? .wide : time < boards + 0.5 ? .happy : .wink
            pose.gaze = time > saves + 0.35 && time < sips - 0.1 ? CGPoint(x: 1, y: -0.2) : CGPoint(x: 0, y: -1)
            pose.tipsy = set.ease(gulps, gulps + 0.4)
            pose.mouth = set.ease(sips, sips + 0.15) - set.ease(gulps - 0.08, gulps)
            pose.tongue = set.ease(gulps + 0.1, gulps + 0.25) - set.ease(leaves - 0.3, leaves - 0.1)
            // It nods the glass off its head, swallows, and tosses him up.
            pose.squash += 0.5 * sin(.pi * set.progress(gulps, gulps + 0.25))
            pose.squash += 0.6 * (set.ease(leaves - 0.25, leaves - 0.05) - set.ease(leaves - 0.05, leaves + 0.05))
            pose.headLift = 9 * toast(set) + 18 * sin(.pi * set.progress(sips - 0.08, sips + 0.15))
            pose.headLift += 70 * sin(.pi * set.progress(leaves - 0.05, leaves + 0.3))
            // The mouth meets the champagne.
            pose.nod = -0.55 * pose.mouth
            pose.crawl = set.ease(leaves - 0.3, leaves)
            return pose
        }
        pose.eyes = time < wipes + 0.1 ? .dozing : time < minds ? .wide : .annoyed
        pose.gaze = CGPoint(x: time < trips ? -0.8 : 0.9, y: -0.5)
        let scrubbed = set.ease(wipes, wipes + 0.1) - set.ease(goesOn - 0.1, goesOn)
        pose.squash = 0.18 * scrubbed * sin((time - wipes) * scrubbing)
        pose.tail = 0.35 * (set.ease(minds, minds + 0.2) - set.ease(3.6, 3.9)) + 0.12 * sin(time * 9) * set.ease(3, 3.2)
        pose.tail *= 1 - set.ease(peels, peels + 0.3)
        pose.rise = set.progress(peels, standsUp)
        return pose
    }

    private static func drawRug(_ set: StageSet, _ context: GraphicsContext) {
        var rug = context
        if set.time < lands {
            rug.translateBy(x: home + yank(set), y: 170 * (1 - set.ease(0, 0.6)))
            TigerRug.draw(self.rug(set), in: rug)
            return
        }
        TigerRug.draw(self.rug(set), in: afterTheFlight(set, context))
        slippedBow(set, context)
    }

    /// Where the rug is after it has landed like a wet cloth. It gives way once more when he lands on it.
    private static func afterTheFlight(_ set: StageSet, _ context: GraphicsContext) -> GraphicsContext {
        func splat(_ moment: Double) -> Double {
            set.time < moment ? 0 : exp((moment - set.time) * 8) * cos((set.time - moment) * 24)
        }
        let flat = splat(lands) + 0.4 * splat(boards)
        var rug = context
        rug.translateBy(x: self.flat + ride(set), y: 0)
        rug.scaleBy(x: 1 + 0.2 * flat, y: 1 - 0.6 * flat)
        return rug
    }

    /// The bow tie hangs from its chin.
    private static func slippedBow(_ set: StageSet, _ context: GraphicsContext) {
        var bow = afterTheFlight(set, context)
        bow.translateBy(x: TigerRug.headX - 44, y: -4 - rug(set).headLift)
        bow.rotate(by: .radians(0.35))
        bow.scaleBy(x: 1.6, y: 1.6)
        Butler.bow(in: bow)
    }

    /// It takes a run-up to the front, and pulls itself back under his feet.
    private static func yank(_ set: StageSet) -> CGFloat {
        let windsUp = set.ease(trips - 0.35, trips - 0.08) * (1 - set.progress(trips, trips + 0.12))
        return 26 * windsUp - 125 * (set.progress(trips, trips + 0.12) - set.ease(trips + 0.42, peels))
    }

    private static func speedLines(_ set: StageSet, _ context: GraphicsContext) {
        let way = set.progress(trips + 0.06, trips + 0.34)
        guard way > 0, way < 1 else { return }
        for (y, length) in [(-14.0, 90.0), (-36, 130), (-58, 80)] {
            let end = home + 235 - 60 * way
            context.tube(.line([(end - length * (1 - way), y), (end, y)]), 3.5, Paint.snow, edge: 6.5)
        }
    }

    // MARK: The tiger

    private static func drawTiger(_ set: StageSet, _ context: GraphicsContext) {
        let pose = tiger(set)
        UprightTiger.draw(
            pose, in: context.turning(around: pose.place.x, way: turning(set)))
    }

    private static func turning(_ set: StageSet) -> Double { set.progress(turns - 0.16, turns + 0.16) }

    private static func tiger(_ set: StageSet) -> UprightTiger.Pose {
        let time = set.time
        var pose = UprightTiger.Pose()
        pose.place.x = home + TigerRug.heel
        pose.wag = sin(time * 4)
        if time < setsOff { getDressed(&pose, set) } else { serve(&pose, set) }
        // The tray comes along in front of it.
        let away = abs(1 - 2 * turning(set))
        pose.nearHand.x *= away / Gait.width(turning: turning(set))
        pose.nearHand.y += 44 * (1 - away)
        pose.place.y -= 14 * (1 - away)
        pose.face.eyes = eyes(set)
        if time >= turns { pose.face.gaze = CGPoint(x: 1, y: time < revenge ? 0.8 : -0.4) }
        return pose
    }

    /// It shakes the dust off, catches the tray and puts on the bow tie.
    private static func getDressed(_ pose: inout UprightTiger.Pose, _ set: StageSet) {
        let time = set.time
        let shakes = 1 - set.ease(standsUp + 0.2, standsUp + 0.5)
        pose.lean = 0.13 * sin((time - standsUp) * 32) * shakes - 0.04 * set.ease(tied, setsOff)
        pose.hip = UprightTiger.standing - 10 * sin(.pi * set.progress(catches, catches + 0.25))
        pose.nearFoot.y = pose.hip
        pose.farFoot.y = pose.hip
        pose.nearHand = CGPoint(x: 64, y: -30).mixed(
            with: UprightTiger.carrying, by: set.ease(catches - 0.4, catches - 0.1))
        let plucks = set.ease(dresses - 0.4, dresses - 0.05)
        let ties = set.ease(dresses, dresses + 0.25)
        pose.farHand = UprightTiger.behindTheBack.mixed(with: snatch, by: plucks)
            .mixed(with: CGPoint(x: -6, y: UprightTiger.collar.y + 10), by: ties)
            .mixed(with: UprightTiger.behindTheBack, by: set.ease(tied, setsOff))
        // It snaps into place.
        let age = time - tied
        pose.bow = time < tied ? 0 : 1 + 0.5 * exp(-age * 7) * cos(age * 22)
        pose.nod = -0.12 * set.ease(dresses + 0.3, dresses + 0.6)
        pose.face.gaze = CGPoint(x: time < catches ? 0.4 : -0.3, y: -1)
    }

    /// The bow tie is on.
    private static let tied = dresses + 0.3

    /// Where its free paw takes the bow tie out of the air.
    private static let snatch = CGPoint(x: -72, y: -120)

    private static func serve(_ pose: inout UprightTiger.Pose, _ set: StageSet) {
        let time = set.time
        pose.nod = -0.12
        func go(_ from: CGFloat, _ to: CGFloat, _ start: Double, _ end: Double) {
            pose.place.x = from + (to - from) * set.progress(start, end)
            let amount = set.ease(start, start + 0.12) * (1 - set.ease(end - 0.1, end))
            pose.walk(stride: 36, lift: 20, amount: amount)
            pose.lean = 0.06 * sin(pose.place.x / 23) * amount - 0.04
        }
        switch time {
        case ..<tramples: go(home + TigerRug.heel, onHisBack, setsOff, tramples)
        case ..<stepsDown: wipePaws(&pose, set)
        case ..<showsOff: go(onHisBack, stageRight, stepsDown, showsOff)
        case ..<turns: showOff(&pose, set)
        default:
            pose.isLeft = true
            go(stageRight, stumbles, returns, revenge)
            // The paw that will not make it.
            let steps = set.ease(revenge - 0.2, revenge)
            pose.nearFoot = pose.nearFoot.mixed(with: CGPoint(x: 38, y: pose.hip - 42), by: steps)
            pose.lean += 0.22 * set.ease(revenge - 0.1, takesOff)
            if time >= takesOff { fly(&pose, set) }
        }
        let onTop = StageSet.ease(-50, 25, at: pose.place.x) - StageSet.ease(235, 300, at: pose.place.x)
        if time < turns { pose.place.y = -44 * onTop }
        // Its tail stays out of his face.
        if time < showsOff { pose.tail = 0.4 + 0.5 * set.ease(stepsDown, stepsDown + 0.3) }
    }

    /// Exactly as the butler did it.
    private static func wipePaws(_ pose: inout UprightTiger.Pose, _ set: StageSet) {
        let age = set.time - tramples
        let amount = set.ease(tramples, tramples + 0.15) * (1 - set.ease(stepsDown - 0.15, stepsDown))
        pose.place.x = onHisBack
        let scrub = scrape(age, set, until: stepsDown)
        pose.hip -= 9 * amount
        pose.nearFoot.y = pose.hip
        pose.farFoot.y = pose.hip
        if age < changesFeet {
            pose.nearFoot = pose.nearFoot.moved(by: scrub)
        } else {
            pose.farFoot = pose.farFoot.moved(by: scrub)
        }
        // It puts its hip into it.
        pose.lean = -0.04 - 0.0035 * scrub.x
        pose.nod = -0.12 + 0.003 * scrub.x
        pose.place.x -= 0.2 * scrub.x
    }

    /// It straightens the bow tie. Everything went very well so far.
    private static func showOff(_ pose: inout UprightTiger.Pose, _ set: StageSet) {
        pose.place.x = stageRight
        let calms = set.ease(turns - 0.25, turns - 0.1)
        let pride = set.ease(showsOff, showsOff + 0.2) - calms
        let tug = sin((set.time - showsOff) * 20)
        pose.farHand = UprightTiger.behindTheBack.mixed(with: CGPoint(x: -14 + 4 * tug, y: -100), by: pride)
        pose.bow = 1 + 0.08 * tug * pride
        pose.lean = -0.04 - 0.07 * pride
        pose.nod = -0.12 - 0.06 * pride
        pose.tail = 0.9 - 0.5 * calms
    }

    /// A somersault over his head, and it lands where it belongs.
    private static func fly(_ pose: inout UprightTiger.Pose, _ set: StageSet) {
        let way = set.progress(takesOff, lands)
        pose.place.x = stumbles + (flat - stumbles) * way
        pose.place.y = -285 * sin(.pi * pow(way, 0.9))
        // It faces left, so this turns it over its head until the head is on the right.
        pose.angle = 1.5 * .pi * StageSet.smooth(way)
        pose.hip = UprightTiger.standing + (40 - UprightTiger.standing) * way
        // The face turns up in time.
        (pose.lean, pose.nod) = (0.18 * (1 - way), -0.12 * (1 - way) + .pi / 2 * StageSet.ease(0.5, 1, at: way))
        let kick = 18 * sin(set.time * 22)
        let opens = set.ease(takesOff, takesOff + 0.2)
        pose.nearFoot = CGPoint(x: 38, y: pose.hip - 42).mixed(with: CGPoint(x: 34 + kick, y: 70), by: opens)
        pose.farFoot = pose.farFoot.mixed(with: CGPoint(x: -30 - kick, y: 70), by: opens)
        pose.nearHand = UprightTiger.carrying.mixed(with: CGPoint(x: 92, y: -140), by: opens)
            .mixed(with: CGPoint(x: 98, y: -50), by: StageSet.ease(0.45, 0.75, at: way))
        pose.farHand = UprightTiger.behindTheBack.mixed(with: CGPoint(x: -90, y: -135), by: opens)
    }

    private static func eyes(_ set: StageSet) -> TigerRug.Eyes {
        switch set.time {
        case ..<(catches - 0.4): .annoyed
        case ..<dresses: .wide
        case ..<(dresses + 0.5): .happy
        case ..<tramples: .dozing
        case ..<stepsDown: .happy
        case ..<(showsOff + 0.45): .dozing
        case ..<(turns - 0.2): .wink
        // Why not once more?
        case ..<returns: .wide
        case ..<(revenge - 0.1): .happy
        default: .wide
        }
    }

    // MARK: The bow tie

    /// It flies off when he falls, and flutters down into the paw of the tiger.
    private static func bowTie(_ set: StageSet, _ context: GraphicsContext) {
        guard set.time >= trips, set.time < tied else { return }
        let start = CGPoint(x: home + 98, y: -210)
        let tiger = tiger(set.at(max(set.time, dresses)))
        let hand = tiger.onStage(tiger.farHand)
        let way = set.progress(trips, dresses)
        // Up like a stone and down like a leaf.
        let height = way < 0.3 ? 560 * sin(way / 0.3 * .pi / 2) : 560 * (1 - StageSet.smooth((way - 0.3) / 0.7))
        let straight = start.mixed(with: hand, by: way)
        let place = CGPoint(x: straight.x, y: straight.y - height)
        let flutter = sin(set.time * 6) * set.ease(trips + 0.6, trips + 1.2) * (1 - set.ease(dresses - 0.3, dresses))
        var bow = context
        bow.translateBy(x: place.x + 70 * flutter - 80 * sin(.pi * way), y: place.y)
        bow.rotate(by: .radians(0.7 * flutter))
        bow.scaleBy(x: 1.35, y: 1.35)
        Butler.bow(in: bow)
    }

    // MARK: The tray

    /// Where the tray is while somebody holds it.
    private static func holder(_ set: StageSet) -> CGPoint {
        if set.time < trips { return butler(set).tray }
        if set.time < revenge {
            let (tiger, turning) = (tiger(set), turning(set))
            return CGPoint(
                x: tiger.place.x + (tiger.tray.x - tiger.place.x) * Gait.width(turning: turning), y: tiger.tray.y)
        }
        let pose = butler(set)
        let sole = pose.onStage(pose.nearFoot)
        return CGPoint(x: sole.x + 6, y: sole.y - 6)
    }

    private static func tray(_ set: StageSet, _ context: GraphicsContext) {
        let time = set.time
        let throwing: (start: Double, end: Double)? =
            time < trips ? nil : time < revenge ? (trips, catches) : (revenge, saves)
        let height: CGFloat = time < revenge ? 420 : 450
        let from = throwing.map { holder(set.at($0.start - 0.001)) } ?? .zero
        func place(_ slot: CGFloat, _ late: Double, _ higher: CGFloat) -> (CGPoint, Double) {
            guard let throwing else {
                let hand = holder(set)
                return (CGPoint(x: hand.x + slot, y: hand.y), 0)
            }
            let end = throwing.end + late
            let to = holder(set.at(max(time, end)))
            let way = set.progress(throwing.start, end)
            let point = Drinks.arc(from, to, way, height: height + higher)
            // Not in front of his face, and out of the way of the tiger that flies there as well.
            let aside =
                time < revenge
                ? 130 * sin(.pi * way.squareRoot()) : 190 * sin(.pi * StageSet.progress(0.14, 1, at: way))
            // The glasses part in the air.
            let apart = 1 + 1.4 * sin(.pi * way.squareRoot())
            return (CGPoint(x: point.x + slot * apart + aside, y: point.y), way)
        }
        let (plate, turned) = place(0, 0, 0)
        Drinks.spinning(at: plate, turns: turned * 2, context, Drinks.plate)
        for (index, slot) in Drinks.slots.enumerated() {
            // The butler catches one with his hand, and the tiger gets one as well.
            let isForTheButler = time >= revenge && index == 1
            let isForTheTiger = time >= revenge && index == 2
            if isForTheTiger || (isForTheButler && time >= grabs) { continue }
            var (glass, turned) = place(slot, 0.1 + 0.12 * Double(index), 40 + 45 * CGFloat(index))
            if isForTheButler {
                let caught = set.at(grabs)
                let (pose, tray) = (butler(caught), holder(caught))
                let hand = pose.onStage(pose.farHand)
                glass.x += (hand.x - tray.x) * turned
                glass.y += (hand.y + Drinks.grip + rise - tray.y) * turned
            }
            Drinks.spinning(
                at: CGPoint(x: glass.x, y: glass.y - rise - hop(index, set)), turns: [2, -2, 3][index] * turned, context
            ) { Drinks.glass(in: $0) }
        }
    }

    /// How far the glasses stand above the middle of the tray.
    private static let rise: CGFloat = 2

    /// The glasses jump when he lands on the rug.
    private static func hop(_ index: Int, _ set: StageSet) -> CGFloat {
        let begin = boards + 0.04 * Double(index)
        // They stay up a little longer than the tray does.
        let lag = 16 * sin(.pi * set.progress(leaves + 0.25 + 0.04 * Double(index), boards + 0.02))
        return lag + 24 * sin(.pi * set.progress(begin, begin + 0.3))
    }

    /// The third glass lands on the head of the rug, which tosses it up, catches the champagne with its mouth, and leaves
    /// the glass to the tray.
    private static func tigersGlass(_ set: StageSet, _ context: GraphicsContext) {
        guard set.time >= revenge else { return }
        let from = holder(set.at(revenge - 0.001))
        let arrives = sips + 0.85
        func tossed(_ time: Double) -> (place: CGPoint, way: Double) {
            let way = StageSet.progress(sips, arrives, at: time)
            let tray = holder(set.at(max(time, arrives)))
            let head = CGPoint(x: flat + TigerRug.headX, y: -88 - rug(set.at(min(time, sips))).headLift)
            return (Drinks.arc(head, CGPoint(x: tray.x + Drinks.slots[2], y: tray.y - rise), way, height: 150), way)
        }
        let falls = set.progress(revenge, sips - 0.55)
        var (place, way) = tossed(set.time)
        place = Drinks.arc(CGPoint(x: from.x + Drinks.slots[2], y: from.y), place, falls, height: 440)
        place.y -= hop(2, set)
        Drinks.spinning(at: place, turns: way - 3 * falls, context) {
            Drinks.glass(full: 1 - StageSet.progress(0.3, 0.6, at: way), in: $0)
        }
        swallow(set, context) { time in
            let (place, way) = tossed(time)
            // Out of the rim, which is below when it pours.
            let turn = 2 * .pi * way
            return CGPoint(x: place.x + 27 * sin(turn), y: place.y - 20 - 27 * cos(turn))
        }
    }

    /// The champagne on its way from `rim` into the mouth of the rug.
    private static func swallow(_ set: StageSet, _ context: GraphicsContext, rim: (Double) -> CGPoint) {
        let mouth = CGPoint(x: flat + TigerRug.headX + 19, y: -11)
        let stream: [(place: CGPoint, half: CGFloat)] = (0...30).compactMap { index in
            let pours = sips + 0.26 + 0.008 * Double(index)
            let drop = set.progress(pours, pours + 0.3)
            guard drop > 0, drop < 1 else { return nil }
            // It bends into the mouth, and both ends are thin.
            let place = Drinks.arc(rim(pours), mouth, drop * drop * 0.6 + drop * 0.4, height: 22)
            return (place, 1 + 7 * sin(.pi * (0.12 + 0.8 * Double(index) / 30)))
        }
        guard let first = stream.first, let last = stream.last, stream.count > 2 else { return }
        let length = hypot(last.place.x - first.place.x, last.place.y - first.place.y)
        let across = CGPoint(
            x: (last.place.y - first.place.y) / length, y: (first.place.x - last.place.x) / length)
        let right = stream.map { ($0.place.x + across.x * $0.half, $0.place.y + across.y * $0.half) }
        let left = stream.map { ($0.place.x - across.x * $0.half, $0.place.y - across.y * $0.half) }
        context.paint(.blob(right + left.reversed()), Drinks.sparkling, outline: 1.5)
    }

    // MARK: Dust

    /// What comes off the soles.
    private static func crumbs(
        at place: CGPoint, from start: Double, until end: Double, _ set: StageSet, _ context: GraphicsContext
    ) {
        let (rate, life) = (18.0, 0.6)
        for index in 0..<Int((end - start) * rate) {
            let age = set.time - start - Double(index) / rate
            guard age > 0, age < life else { continue }
            let speed = 130 + 220 * scatter(index, 71)
            context.ball(
                place.x - speed * age, place.y - (190 + 150 * scatter(index, 72)) * age + 620 * age * age,
                3.5 + 3.5 * scatter(index, 73), dirt, outline: 1.1)
        }
    }

    private static let dirt = Color(hex: 0x6B4A2F)

    /// A cloud over `area` for a moment. It hides how the rug turns into the tiger.
    private static func dust(over area: CGRect, since: Double, _ set: StageSet, _ context: GraphicsContext) {
        let (before, life) = (0.14, 0.75)
        let age = set.time - since + before
        guard age > 0, age < life else { return }
        let grows = 1 - pow(1 - StageSet.progress(0, before, at: age), 2)
        let leaves = StageSet.progress(before + 0.12, life, at: age)
        let count = area.height > 100 ? 40 : 16
        let puffs = (0..<count).map { index in
            // The golden angle spreads them evenly.
            let angle = Double(index) * 2.4
            let reach = (Double(index) / Double(count)).squareRoot() * (0.55 + 0.45 * grows + 0.55 * leaves)
            let size = area.height > 100 ? 22 + 40 * scatter(index, 62) : 13 + 22 * scatter(index, 62)
            let radius = size * (0.3 + 0.7 * grows) * (1 - 0.35 * leaves)
            return Path.circle(
                area.midX + cos(angle) * reach * area.width / 2,
                area.midY + sin(angle) * reach * area.height / 2 - 40 * leaves, radius)
        }
        var cloud = context
        cloud.opacity = 1 - leaves
        cloud.drawLayer { layer in
            for puff in puffs { layer.ink(puff, 3) }
            for puff in puffs { layer.fill(puff, with: .color(dustColor)) }
            for puff in puffs {
                let box = puff.boundingRect
                layer.fill(
                    .oval(box.midX - box.width * 0.12, box.midY - box.width * 0.14, box.width * 0.6, box.width * 0.55),
                    with: .color(dustColor.lighter(0.55)))
            }
        }
    }

    private static let dustColor = Color(hex: 0xEADFCB)
}
