import MerryCore
import SwiftUI

/// A butler pours for four guests who aren't there. Somebody has to empty the glasses, so he does, round after round.
/// When he falls asleep under the tablecloth, the guests raise their glasses to him.
enum TableForOneShow: SurpriseShow {
    static let stills = [
        (name: "table-for-one", time: 3.0), (name: "table-for-one-wobbly", time: 14.8),
        (name: "table-for-one-guests", time: 22.95),
    ]

    static func emblem(_ box: GraphicsContext) {
        var chair = box
        chair.translateBy(x: 24, y: 76)
        chair.scaleBy(x: 0.27, y: 0.27)
        LaidTable.chair(0, in: chair)
        chair.translateBy(x: 0, y: LaidTable.hatHeight)
        LaidTable.hat(1, in: chair)
        var glass = box
        glass.translateBy(x: 50, y: 60)
        glass.scaleBy(x: 0.85, y: 0.85)
        Drinks.glass(in: glass)
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        // The origin is on the floor below the middle of the table.
        var stage = set.mirrored(context)
        stage.translateBy(x: set.size.width / 2, y: set.ground - 26)
        stage.scaleBy(x: scale(set), y: scale(set))
        var room = stage
        room.translateBy(
            x: 0,
            y: 350 * (1 - set.ease(0, 0.6) + pow(set.progress(sinks, set.duration), 2))
                - 12 * sin(.pi * set.progress(0.55, 0.85)))
        let butler = butler(set)
        laidTable(butler, set, room)
        service(butler, set, front: set.time < lands ? stage : room, room)
        snore(butler, set, room)
        party(set, room)
    }

    private static func laidTable(_ butler: Butler.Pose, _ set: StageSet, _ room: GraphicsContext) {
        for seat in seats {
            var place = room
            place.translateBy(x: LaidTable.seats[seat], y: 0)
            LaidTable.chair(seat, in: place)
        }
        for seat in seats where !wearsHat(of: seat, set) { hat(seat, set, room) }
        LaidTable.table(in: room)
        if set.time < drops { cloth(butler, set, room) }
        for seat in seats { plate(seat, set, room) }
        for seat in seats where !isInHand(seat, set) && set.time < rises { glass(seat, set, room) }
    }

    /// The butler and what he holds, wears and spills. He walks in `front` of the table, which is in the `room`.
    private static func service(
        _ butler: Butler.Pose, _ set: StageSet, front: GraphicsContext, _ room: GraphicsContext
    ) {
        let turn = turning.first { set.time < $0 + 0.08 } ?? turning[0]
        let figure = front.turning(around: butler.place.x, way: set.progress(turn - 0.08, turn + 0.08))
        drawButler(butler, set, figure)
        let isHatOnHead = set.time > wears && !(wantsItsHat..<givesHatBack + 0.7).contains(set.time)
        if isHatOnHead { borrowedHat(butler, set, figure) }
        stream(butler, set, front)
        // The champagne runs into the glass.
        if let serving = serving(set), set.time < serving.poured { glass(serving.seat, set, room) }
        bubbles(butler, set, front)
        clink(butler, set, front)
        room.impactStars(
            at: CGPoint(x: butler.place.x - 150, y: -30), age: set.time - lands - 0.05, count: 9, reach: 70)
        fallenCloth(butler, set, room)
        if !isHatOnHead { borrowedHat(butler, set, front) }
    }

    /// The cloth comes down on him after he has landed.
    private static func fallenCloth(_ butler: Butler.Pose, _ set: StageSet, _ room: GraphicsContext) {
        guard set.time >= drops else { return }
        cloth(butler, set, room)
        // He never lets go of it, even while it covers him.
        if !(drops + 0.4..<drops + 0.8).contains(set.time) {
            let fist = butler.onStage(butler.nearHand)
            room.ball(fist.x, fist.y, Butler.fist, Paint.snow)
        }
        for seat in seats { plate(seat, set, room) }
        for seat in seats where set.time < rises { glass(seat, set, room) }
    }

    /// The guests drink to him.
    private static func party(_ set: StageSet, _ room: GraphicsContext) {
        guard set.time >= rises else { return }
        for seat in seats { glass(seat, set, room) }
        var sparks = room
        sparks.translateBy(x: 0, y: clinkHeight - 50)
        sparks.scaleBy(x: 1.7, y: 1.7)
        sparks.opacity = 1 - set.ease(clinks + 0.35, clinks + 0.7)
        sparks.impactStars(at: .zero, age: (set.time - clinks - 0.05) * 0.8, count: 13, reach: 80)
    }

    private static func scale(_ set: StageSet) -> CGFloat { set.scale(toFit: 1000, atMost: 1.25) }

    // MARK: Moments

    private static let seats = 0..<LaidTable.seats.count

    /// He pours for one guest, raises the glass to the empty chair and drinks it himself.
    private struct Serving {
        enum Manner { case toasts, gulps, clinks, bows }

        let seat: Int
        let start: Double
        let pace: Double
        /// How long he gives the guest to take the glass.
        var wait = 0.0
        var manner = Manner.toasts
        /// How long he stares at a hat with the glass in the air.
        var stare = 0.0
        /// How high above the glass he dares to pour.
        var height: CGFloat = 16

        var poured: Double { start + 0.4 * pace }
        var takes: Double { poured + wait }
        var toasts: Double { takes + 0.16 * pace }
        var drinks: Double { takes + (manner == .gulps ? 0.22 : 0.44) * pace + stare }
        var empty: Double { drinks + 0.26 * pace }
        var end: Double { drinks + 0.56 * pace }
    }

    /// From the left to the right with dignity, and back with less.
    private static let firstRound = [
        Serving(seat: 0, start: 1.8, pace: 1.1, wait: 1.45, height: 6),
        Serving(seat: 1, start: 5.05, pace: 0.75, manner: .gulps),
        Serving(seat: 2, start: 6.2, pace: 0.8, manner: .clinks),
        Serving(seat: 3, start: 7.55, pace: 0.85, wait: 0.55, manner: .bows),
    ]
    /// The first hat greets him back, and the last one is a present.
    private static let secondRound = [
        Serving(seat: 3, start: 9.75, pace: 0.95, stare: 0.9, height: 62),
        Serving(seat: 1, start: 13.6, pace: 0.9, wait: 1.35),
    ]
    /// Between the two he drinks to the third guest, straight from the bottle.
    private static let swigs = 12.2
    private static let swigged = 13.05
    private static let servings = firstRound + secondRound
    /// When he turns around for the second round, and for the third.
    private static let turnsBack = 9.65
    private static let turnsAgain = 16.75
    private static let turning = [turnsBack, turnsAgain]
    /// In the third round he doesn't stop to pour.
    private static let runs = 16.9
    private static let stops = 18.5
    private static let tips = 19.45
    /// He takes the cloth down with him, throws it up, and it comes down on him.
    private static let lands = 20.0
    private static let drops = 20.36
    /// The guests.
    private static let wantsItsHat = 21.8
    private static let hasItsHat = 22.35
    private static let rises = 22.8
    private static let clinks = 23.45
    private static let theyDrink = 24.2
    private static let theyPut = 25.0
    private static let givesHatBack = 25.35
    private static let sinks = 27.4

    private static let hiccups = [7.34, 9.31, 13.15, 16.35]

    /// How much he has had, from 0 to 1.
    private static func drunk(_ set: StageSet) -> Double { 0.45 * set.ease(6, 10) + 0.55 * set.ease(10, 16.5) }

    /// How long a hiccup lifts him. Two of them cost him his hair and his moustache.
    private static let hic = 0.32

    private static func hiccup(_ set: StageSet) -> Double {
        hiccups.map { sin(.pi * set.progress($0, $0 + hic)) }.max() ?? 0
    }

    private static func breath(_ set: StageSet) -> CGFloat {
        5 * set.ease(drops + 0.9, drops + 1.3) * sin((set.time - lands) * 3.4)
    }

    // MARK: Where he stands

    /// How far he stands from the chair, and from the glass, of the guest he serves.
    private static let besideChair: CGFloat = 146
    private static let besideGlass: CGFloat = 44
    private static let startX: CGFloat = -442
    /// Beside the table, where everybody can see him.
    private static let endX: CGFloat = 402

    /// Where he is when. He walks between two places that differ.
    private static func stops(_ set: StageSet) -> [(time: Double, x: CGFloat)] {
        let rounds = servings.flatMap { serving in
            let forward: CGFloat = serving.start < turnsBack ? 1 : -1
            let place = LaidTable.seats[serving.seat] - forward * besideChair
            // A step forward to put the glass down.
            return [
                (time: serving.start, x: place), (time: serving.empty, x: place),
                (time: serving.end, x: place + forward * 1.9 * besideGlass),
            ]
        }
        let enters = [(time: 0.3, x: -set.size.width / 2 / scale(set) - 140)]
        let runs = [
            (time: turnsAgain, x: startX), (time: runs, x: startX), (time: stops, x: endX),
            (time: set.duration, x: endX),
        ]
        let swig = [swigs, swigged].map { (time: $0, x: LaidTable.seats[2] + besideChair) }
        return enters + (rounds + swig).sorted { $0.time < $1.time } + runs
    }

    private static func serving(_ set: StageSet) -> Serving? {
        servings.first { set.time >= $0.start && set.time < $0.end }
    }

    // MARK: The butler

    private static func butler(_ set: StageSet) -> Butler.Pose {
        var pose = Butler.Pose()
        let (time, drunk) = (set.time, drunk(set))
        pose.isLeft = time >= turnsBack && time < turnsAgain
        pose.mess = time < hiccups[1] + hic / 2 ? 0 : time < hiccups[2] + hic / 2 ? 1 : 2
        pose.hasPlaster = false
        pose.tipsy = drunk
        pose.mood = mood(set)
        (pose.nearHand, pose.farHand) = (idle, resting)
        walk(&pose, set)
        let sway = sin(time * 3.3) + 0.5 * sin(time * 5.1 + 1)
        pose.lean += 0.25 * drunk * sway
        pose.nod += 0.2 * drunk * sin(time * 2.7 + 2)
        pose.place.x += 15 * drunk * sin(time * 3.3 + 0.6)
        pose.place.y -= 30 * hiccup(set)
        // His hair shoots up.
        let age = max(0, time - hiccups[1] - hic / 2)
        pose.strands = 1 - exp(-9 * age) * cos(20 * age)
        pose.nod -= 0.35 * hiccup(set)
        if let serving = serving(set) { serve(serving, &pose, set) } else { letGo(&pose, set) }
        swig(&pose, set)
        for turn in turning { pose.place.y -= 14 * sin(.pi * set.progress(turn - 0.08, turn + 0.08)) }
        if time >= turnsAgain { pourOnTheRun(&pose, set) }
        if time >= stops { lastToast(&pose, set) }
        if time >= tips { fall(&pose, set) }
        return pose
    }

    /// The empty hand on his waistcoat, and the one with the bottle.
    private static let idle = CGPoint(x: 30, y: -42)
    private static let resting = CGPoint(x: -38, y: -28)

    private static func walk(_ pose: inout Butler.Pose, _ set: StageSet) {
        let stops = stops(set)
        let next = stops.firstIndex { $0.time > set.time } ?? stops.count - 1
        let (from, to) = (stops[max(0, next - 1)], stops[next])
        pose.place.x = from.x + (to.x - from.x) * set.progress(from.time, to.time)
        guard from.x != to.x else { return }
        let speed = abs(to.x - from.x) / (to.time - from.time)
        let amount = set.ease(from.time, from.time + 0.1) * (1 - set.ease(to.time - 0.12, to.time))
        pose.walk(stride: min(66, max(38, speed / 11)), lift: 20 + 16 * drunk(set), amount: amount)
        pose.flap = (0.12 + 0.3 * min(1, speed / 700)) * amount
    }

    private static func mood(_ set: StageSet) -> Butler.Mood {
        if hiccups.contains(where: { ($0..<$0 + hic).contains(set.time) }) { return .shocked }
        return switch set.time {
        case secondRound[0].toasts + 0.12..<secondRound[0].drinks - 0.35: .shocked
        case firstRound[0].poured + 0.1..<firstRound[0].takes: .careful
        case ..<firstRound[1].end: .proud
        case ..<firstRound[3].start: .relieved
        case ..<tips: .tipsy
        case ..<(lands + 0.3): .shocked
        case ..<(drops + 0.75): .tipsy
        default: .asleep
        }
    }

    private static func serve(_ serving: Serving, _ pose: inout Butler.Pose, _ set: StageSet) {
        let side: CGFloat = pose.isLeft ? -1 : 1
        let spot = glassSpot(serving.seat, set)
        let starts = set.ease(serving.start, serving.start + 0.17)
        let pours = starts - set.ease(serving.poured, serving.poured + 0.15)
        pose.lean -= 0.1 * pours
        invite(serving, &pose, set)
        let drinks = drinking(serving, set)
        pose.lean -= 0.14 * drinks
        pose.nod -= (serving.manner == .gulps ? 0.75 : 0.5) * drinks
        greet(serving, &pose, set)
        let takes = set.ease(serving.takes, serving.toasts)
        pose.nod += 0.16 * (takes - set.ease(serving.drinks - 0.1, serving.drinks))
        // He bends down to the table.
        let bends = set.ease(serving.takes - 0.2, serving.takes) - takes + set.ease(serving.empty + 0.05, serving.end)
        pose.lean += bending * bends

        let above = CGPoint(x: spot.x - side * 55, y: spot.y - Drinks.rim - 46 - serving.height)
        pose.farHand = pose.farHand.mixed(with: pose.reach(above), by: pours)
        let grip = pose.reach(CGPoint(x: spot.x, y: spot.y - Drinks.grip))
        let put = putting(serving, pose)
        let sips = pose.sipping(reach: Drinks.rim - Drinks.grip, tilt: -sip)
        let hand = grip.mixed(with: serving.manner == .gulps ? sips : raised, by: takes)
            .mixed(with: sips, by: set.ease(serving.drinks - 0.12, serving.drinks + 0.06))
            .mixed(with: put, by: set.ease(serving.empty + 0.08 * serving.pace, serving.end - 0.03))
        let begins = set.ease(serving.takes - 0.15, serving.takes)
        pose.nearHand = withinReach(pose.nearHand.mixed(with: hand, by: begins))
        lend(&pose, set)
    }

    /// How far he bends down to the table.
    private static let bending = 0.2

    /// Where his hand has to be when he puts the glass back.
    private static func putting(_ serving: Serving, _ pose: Butler.Pose) -> CGPoint {
        pose.reach(CGPoint(x: putSpot(serving), y: LaidTable.top - Drinks.grip))
    }

    /// He straightens up and takes his hand off the glass.
    private static func letGo(_ pose: inout Butler.Pose, _ set: StageSet) {
        guard let last = servings.last(where: { set.time >= $0.end }) else { return }
        let holds = 1 - set.ease(last.end, last.end + 0.2)
        pose.lean += bending * holds
        pose.nearHand = withinReach(pose.nearHand.mixed(with: putting(last, pose), by: holds))
    }

    /// Where he holds a glass while he drinks to somebody.
    private static let raised = CGPoint(x: 82, y: -126)

    /// One guest gets a bow, and one hears a clink. There is only the bottle to do it with.
    private static func greet(_ serving: Serving, _ pose: inout Butler.Pose, _ set: StageSet) {
        if serving.manner == .bows {
            let begin = serving.poured + 0.08
            let bows = set.ease(begin, begin + 0.18) - set.ease(serving.takes - 0.2, serving.takes)
            pose.lean += 0.42 * bows
            pose.nod += 0.3 * bows
            pose.nearHand = idle.mixed(with: CGPoint(x: 16, y: -62), by: bows)
        }
        pose.farHand = pose.farHand.mixed(with: CGPoint(x: 52, y: -122), by: clinking(serving, set))
    }

    private static func clinking(_ serving: Serving, _ set: StageSet) -> Double {
        guard serving.manner == .clinks else { return 0 }
        return set.ease(serving.takes, touches(serving)) - set.ease(touches(serving) + 0.06, serving.drinks + 0.1)
    }

    private static func touches(_ serving: Serving) -> Double { serving.toasts + 0.06 }

    private static func clink(_ pose: Butler.Pose, _ set: StageSet, _ context: GraphicsContext) {
        guard let serving = servings.first(where: { $0.manner == .clinks }) else { return }
        let place = pose.onStage(CGPoint(x: 70, y: -146))
        context.impactStars(at: place, age: set.time - touches(serving), count: 6, reach: 26)
    }

    /// How far a glass is tilted to drink from it.
    private static let sip = 1.35

    /// 1 while he drinks.
    private static func drinking(_ serving: Serving, _ set: StageSet) -> Double {
        set.ease(serving.drinks - 0.08, serving.drinks + 0.1) - set.ease(serving.empty, serving.end - 0.05)
    }

    /// His arms are long, but not that long.
    private static func withinReach(_ hand: CGPoint) -> CGPoint {
        let (x, y) = (hand.x - Butler.shoulder.x, hand.y - Butler.shoulder.y)
        let length = max(1, hypot(x, y) / 112)
        return CGPoint(x: Butler.shoulder.x + x / length, y: Butler.shoulder.y + y / length)
    }

    /// 1 while he drinks from the bottle.
    private static func swigging(_ set: StageSet) -> Double {
        set.ease(swigs, swigs + 0.16) - set.ease(swigged - 0.16, swigged)
    }

    /// The bottle comes to the front for it.
    private static func swig(_ pose: inout Butler.Pose, _ set: StageSet) {
        let drinks = swigging(set)
        pose.lean -= 0.14 * drinks
        pose.nod -= 0.4 * drinks
        let changes = set.ease(swigs - 0.14, swigs) - set.ease(swigged, swigged + 0.14)
        let between = CGPoint(x: 6, y: -44)
        pose.farHand = pose.farHand.mixed(with: between, by: changes).mixed(with: CGPoint(x: -56, y: -84), by: drinks)
        pose.nearHand = pose.nearHand.mixed(with: between, by: changes)
            .mixed(with: pose.sipping(reach: Drinks.mouth - swigGrip, tilt: swigTilt), by: drinks)
    }

    /// How the bottle is turned then.
    private static let swigTilt = -2.2
    /// How much nearer to its mouth he holds it.
    private static let swigGrip: CGFloat = 22

    /// He offers the first glass to the chair, as if somebody sat there. He waits, looks at whoever watches, and shrugs.
    private static func invite(_ serving: Serving, _ pose: inout Butler.Pose, _ set: StageSet) {
        guard serving.start == firstRound[0].start else { return }
        let begin = serving.poured
        let offers = set.ease(begin, begin + 0.2) - set.ease(begin + 0.5, begin + 0.7)
        let turns = set.ease(begin + 0.75, begin + 0.85)
        let shrugs = set.ease(begin + 0.9, begin + 1.05) - set.ease(begin + 1.25, begin + 1.4)
        pose.lean += 0.26 * offers
        pose.nod += 0.2 * offers - 0.1 * shrugs
        pose.nearHand = idle.mixed(with: CGPoint(x: 78, y: -46), by: offers).mixed(
            with: CGPoint(x: 66, y: -92), by: shrugs)
        pose.farHand = resting.mixed(with: CGPoint(x: -58, y: -78), by: shrugs)
        pose.hip -= 5 * shrugs
        pose.nearFoot.y = pose.hip
        pose.farFoot.y = pose.hip
        pose.gaze = CGPoint(x: 0.95 - 1.15 * turns, y: 0.1 * turns)
    }

    // MARK: The hat

    /// The seat whose hat hops onto his head, and when.
    private static var theft: Serving { secondRound[1] }

    private static func wearsHat(of seat: Int, _ set: StageSet) -> Bool {
        seat == theft.seat && set.time >= lends && !(hasItsHat..<givesHatBack).contains(set.time)
    }

    private static func lend(_ pose: inout Butler.Pose, _ set: StageSet) {
        guard set.time > lends, set.time < theft.takes else { return }
        // He sees it coming, and thinks that it suits him.
        if set.time < wears + 0.55 { (pose.mood, pose.gaze) = (.shocked, CGPoint(x: 0.6, y: -1)) }
        pose.hip -= 12 * sin(.pi * set.progress(wears - 0.03, wears + 0.2))
        pose.nearFoot.y = pose.hip
        pose.farFoot.y = pose.hip
        let pride = set.ease(wears + 0.5, wears + 0.65) - set.ease(theft.takes - 0.12, theft.takes)
        pose.lean -= 0.14 * pride
        pose.nod -= 0.16 * pride
        if pride > 0.4 { pose.mood = .proud }
    }

    private static var lends: Double { theft.poured + 0.05 }
    /// When the hat is on his head.
    private static var wears: Double { lends + 0.45 }

    /// Where the hat sits on his head, and how it is turned.
    private static func head(_ pose: Butler.Pose) -> (place: CGPoint, turn: Double) {
        (pose.onStage(pose.onHead(CGPoint(x: 10, y: -78))), pose.angle + pose.lean + pose.nod - 0.16)
    }

    /// The hats of the guests. They greet him back once he has had enough to see it.
    private static func hat(_ seat: Int, _ set: StageSet, _ context: GraphicsContext) {
        var hat = context
        var lift = 0.0
        let greeting = secondRound[0]
        if seat == greeting.seat {
            lift = set.ease(greeting.toasts, greeting.toasts + 0.18) - set.ease(greeting.drinks - 0.3, greeting.drinks)
        }
        if seat == 2 { lift = 1.8 * sin(.pi * set.progress(swigs + 0.05, swigged)) }
        let late = thirst[seat]
        let drinks =
            set.ease(theyDrink + late, theyDrink + late + 0.2) - set.ease(theyPut + late - 0.35, theyPut + late - 0.15)
        // They put their heads together.
        let meets = set.ease(clinks - 0.3, clinks) - set.ease(clinks + 0.45, clinks + 0.7)
        let inwards: CGFloat = seat < 2 ? 1 : -1
        lift = max(lift, sin(.pi * set.progress(givesHatBack + 0.55, givesHatBack + 1.1)), 0.5 * meets)
        // In the first round they only turn after him, behind his back.
        let left = firstRound[seat].end
        let after = set.ease(left, left + 0.2) - set.ease(left + 0.75, left + 1)
        hat.translateBy(x: LaidTable.seats[seat] + 14 * inwards * meets + 5 * after, y: LaidTable.hatHeight - 26 * lift)
        let crooked = seat.isMultiple(of: 2) ? 0.1 : -0.1
        let greets = 0.25 * min(1, lift - 0.5 * meets) + 0.22 * inwards * meets
        hat.rotate(by: .radians(crooked + greets - 0.3 * drinks + 0.24 * after))
        LaidTable.hat(seat, in: hat)
    }

    private static func drawButler(_ pose: Butler.Pose, _ set: StageSet, _ context: GraphicsContext) {
        let turn = pose.angle + pose.lean
        let isBottleInFront = pose.farHand.x > 24
        Butler.draw(
            pose, in: context,
            near: { hand in
                if (swigs..<swigged).contains(set.time) {
                    var bottle = hand
                    let hangs = bottleTilt(set)
                    bottle.rotate(by: .radians(hangs + (swigTilt - hangs) * swigging(set) - turn))
                    bottle.translateBy(x: 0, y: swigGrip * swigging(set))
                    Drinks.bottle(in: bottle)
                }
                guard let serving = serving(set), set.time >= serving.takes else { return }
                var glass = hand
                glass.rotate(by: .radians(-turn - sip * drinking(serving, set)))
                glass.translateBy(x: 0, y: Drinks.grip)
                Drinks.glass(full: full(serving.seat, set), in: glass)
            },
            far: { hand in
                guard !isBottleInFront, !(swigs..<swigged).contains(set.time) else { return }
                var bottle = hand
                bottle.rotate(by: .radians(bottleTilt(set) - turn))
                Drinks.bottle(in: bottle)
            })
        guard isBottleInFront else { return }
        // His arm is behind him, but nothing may hide what he pours from.
        let hand = pose.onStage(pose.farHand)
        var bottle = context
        bottle.translateBy(x: hand.x, y: hand.y)
        bottle.scaleBy(x: pose.isLeft ? -1 : 1, y: 1)
        bottle.rotate(by: .radians(bottleTilt(set) + turn * set.ease(tips, lands)))
        Drinks.bottle(in: bottle)
        bottle.ball(0, 0, Butler.fist, Paint.snow)
    }

    /// The hat on his head, and its ways from the chair and back.
    private static func borrowedHat(_ pose: Butler.Pose, _ set: StageSet, _ context: GraphicsContext) {
        guard wearsHat(of: theft.seat, set) else { return }
        let (place, turned) = head(pose)
        let way =
            set.ease(lends, wears) - set.ease(wantsItsHat, hasItsHat) + set.ease(givesHatBack, givesHatBack + 0.65)
        let chair = CGPoint(x: LaidTable.seats[theft.seat], y: LaidTable.hatHeight)
        let between = sin(.pi * way)
        var hat = context
        let spot = chair.mixed(with: place, by: way)
        // High over the glasses, or through the gap in the middle of the table.
        let detour: (x: CGFloat, y: CGFloat) = set.time > lands ? (40, 20) : (0, 78)
        hat.translateBy(x: spot.x - detour.x * between, y: spot.y - detour.y * between)
        let size = 1 + 0.25 * between
        // It turns to where he looks while it is in the air.
        let side: CGFloat = pose.isLeft && way > 0.5 ? -1 : 1
        hat.scaleBy(x: size * side, y: size)
        // Like the hats on the other chairs, it is a little crooked there.
        hat.rotate(by: .radians(side * ((pose.isLeft ? -turned : turned) * way - 0.1 * (1 - way))))
        LaidTable.hat(theft.seat, in: hat)
    }

    // MARK: The third round

    /// How near the stream has to come to a glass to run into it.
    private static let catches: CGFloat = 36

    /// How far in front of him the champagne lands.
    private static let pourReach: CGFloat = 153

    private static func pourOnTheRun(_ pose: inout Butler.Pose, _ set: StageSet) {
        let pours = set.ease(turnsAgain, runs + 0.1)
        pose.lean += 0.08 * (pours - set.ease(stops - 0.1, stops + 0.1))
        let above = CGPoint(x: pose.place.x + 84, y: LaidTable.top - 80)
        pose.farHand = resting.mixed(with: pose.reach(above), by: pours)
        pose.nearHand = idle.mixed(with: CGPoint(x: -88, y: -108), by: pours)
    }

    /// One for himself, straight from the bottle.
    private static func lastToast(_ pose: inout Butler.Pose, _ set: StageSet) {
        let up = set.ease(stops, stops + 0.25)
        pose.farHand = pose.farHand.mixed(with: CGPoint(x: 78, y: -142), by: up)
        pose.nearHand = pose.nearHand.mixed(with: CGPoint(x: 60, y: -30), by: up)
        pose.angle = sway(at: set.time) * set.ease(stops, stops + 0.3)
        pose.place.x += Butler.standing * sin(pose.angle)
    }

    /// How far he sways on the spot.
    private static func sway(at time: Double) -> Double { 0.2 * sin((time - stops) * 6.6) }

    /// Backwards like a felled tree, with the tablecloth in his hand.
    private static func fall(_ pose: inout Butler.Pose, _ set: StageSet) {
        let begin = sway(at: tips)
        // He still staggers when he tips over.
        let stagger = pose.place.x - endX - Butler.standing * sin(pose.angle)
        let way = pow(set.progress(tips, lands), 2)
        let bounce = sin(.pi * set.progress(lands, lands + 0.22))
        pose.lean *= 1 - way
        let tilt = begin + (-1.52 - begin) * way
        pose.angle = tilt + 0.1 * bounce
        pose.place.x = endX + Butler.standing * sin(tilt) + stagger * (1 - way)
        pose.hip = max(27, Butler.standing * cos(pose.angle))
        pose.place.y = -14 * bounce
        pose.nod = pose.nod * (1 - way) - 0.1 * way
        pose.flap = 0.5 * sin(.pi * way)
        let kick = 0.5 * way * (1 - set.ease(lands, lands + 0.35))
        pose.nearFoot = CGPoint(x: Butler.Pose.stance + 70 * kick, y: Butler.standing - 24 * kick)
        pose.farFoot = CGPoint(x: -Butler.Pose.stance + 30 * kick, y: Butler.standing)
        let hugs = set.ease(drops + 0.08, drops + 0.6)
        let hold = pose.reach(clutch(pose, set))
        pose.nearHand = pose.nearHand.mixed(with: hold, by: set.ease(tips, tips + 0.12))
            .mixed(with: CGPoint(x: 34, y: -72), by: hugs)
        // The bottle keeps him company.
        pose.farHand = pose.farHand.mixed(with: CGPoint(x: 36, y: -58), by: set.ease(lands, lands + 0.35))
    }

    /// Where he takes hold of the cloth.
    private static let corner = CGPoint(x: 340, y: -78)

    /// The cloth in his hand goes down with him, and then he throws it up over himself.
    private static func clutch(_ pose: Butler.Pose, _ set: StageSet) -> CGPoint {
        corner.mixed(with: CGPoint(x: pose.place.x + 8, y: -52), by: pow(set.progress(tips + 0.12, lands), 2))
            .mixed(with: CGPoint(x: pose.place.x - 40, y: -124), by: set.ease(lands + 0.05, drops - 0.03))
    }

    private static func cloth(_ pose: Butler.Pose, _ set: StageSet, _ context: GraphicsContext) {
        LaidTable.cloth(
            pull: set.progress(drops - 0.05, drops + 0.95), whip: set.ease(lands + 0.05, drops - 0.02),
            grip: LaidTable.Grip(
                from: corner.x, hand: pose.onStage(pose.nearHand),
                hold: set.ease(tips, tips + 0.12) - set.ease(drops + 0.35, drops + 0.85)),
            middle: endX - Butler.standing, breath: breath(set),
            wet: set.time < runs ? -.infinity : pose.place.x + pourReach, in: context)
    }

    // MARK: The bottle

    /// How far the bottle is turned to the front.
    private static func bottleTilt(_ set: StageSet) -> Double {
        let hanging = -0.25 - 0.5 * drunk(set)
        if set.time >= tips { return 0.25 * (1 - set.ease(tips, lands)) }
        if set.time >= turnsAgain {
            let pours = set.ease(turnsAgain, runs) - set.ease(stops - 0.1, stops + 0.15)
            let up = set.ease(stops, stops + 0.25)
            return hanging + (1.95 - hanging) * pours + (0.25 - hanging) * up
        }
        guard let serving = serving(set) else { return hanging }
        let pours =
            set.ease(serving.start, serving.start + 0.15) - set.ease(serving.poured, serving.poured + 0.15)
        return hanging + (2.2 - hanging) * pours + (0.3 - hanging) * clinking(serving, set)
    }

    /// What runs out of the bottle, into a glass or beside it.
    private static func stream(_ pose: Butler.Pose, _ set: StageSet, _ context: GraphicsContext) {
        let side: CGFloat = pose.isLeft ? -1 : 1
        let hand = pose.onStage(pose.farHand)
        let tilt = bottleTilt(set)
        let mouth = CGPoint(
            x: hand.x + side * Drinks.mouth * sin(tilt), y: hand.y - Drinks.mouth * cos(tilt))
        var end = CGPoint(x: mouth.x + side * 8, y: LaidTable.top)
        if let serving = serving(set) {
            guard set.time > serving.start + 0.08, set.time < serving.poured else { return }
            let spot = glassSpot(serving.seat, set)
            end = CGPoint(x: spot.x + side * miss(serving, set), y: spot.y - (miss(serving, set) > 12 ? 0 : 22))
        } else {
            guard set.time > runs + 0.05, set.time < stops - 0.1 else { return }
            // Every glass gets its share on the way.
            let hit = seats.map { glassSpot($0, set) }.first { abs($0.x - end.x) < catches }
            if let hit { end = CGPoint(x: hit.x, y: hit.y - 22) }
        }
        let path = Path { path in
            path.move(to: mouth)
            path.addQuadCurve(to: end, control: CGPoint(x: end.x, y: mouth.y))
        }
        context.tube(path, 4, Drinks.sparkling, edge: 6.4)
        guard end.y == LaidTable.top else { return }
        for index in 0..<5 {
            let part = (set.time * 5 + Double(index) / 5).truncatingRemainder(dividingBy: 1)
            let x = end.x + (CGFloat(index) - 2) * 12 * part
            context.ball(x, end.y - 60 * part * (1 - part), 2.8, Drinks.sparkling, outline: 1)
        }
    }

    /// How far he pours past the glass. In the second round he needs a moment to find it.
    private static func miss(_ serving: Serving, _ set: StageSet) -> CGFloat {
        guard serving.start == secondRound[1].start else { return 0 }
        return 40 * (1 - set.ease(serving.start + 0.16, serving.start + 0.28))
    }

    // MARK: The glasses

    private static func isInHand(_ seat: Int, _ set: StageSet) -> Bool {
        guard let serving = serving(set), serving.seat == seat else { return false }
        return set.time >= serving.takes
    }

    /// He puts each glass down on the other side of the plate, where he needs it in the next round.
    private static func putSpot(_ serving: Serving) -> CGFloat {
        LaidTable.seats[serving.seat] + (serving.start < turnsBack ? besideGlass : -besideGlass)
    }

    /// Where a glass stands on the table.
    private static func glassSpot(_ seat: Int, _ set: StageSet) -> CGPoint {
        let last = servings.last { $0.seat == seat && set.time >= $0.end }
        return CGPoint(x: last.map(putSpot) ?? LaidTable.seats[seat] - besideGlass, y: LaidTable.top)
    }

    private static func full(_ seat: Int, _ set: StageSet) -> Double {
        if set.time >= runs {
            let passes = runs + (stops - runs) * (glassSpot(seat, set).x - pourReach - startX) / (endX - startX)
            return set.progress(passes - 0.06, passes + 0.07)
                - set.ease(theyDrink + thirst[seat] + 0.1, theyPut + thirst[seat] - 0.3)
        }
        return servings.filter { $0.seat == seat }.reduce(0) { sum, serving in
            sum + set.progress(serving.start + 0.1 + (serving.start == secondRound[1].start ? 0.12 : 0), serving.poured)
                - set.progress(serving.drinks, serving.empty)
        }
    }

    /// How much later than the others each guest drinks.
    private static let thirst = [0.08, 0.2, 0, 0.14]

    /// Where the glasses meet when nobody holds them.
    private static let clinkHeight: CGFloat = -368

    /// The way of a glass from its place at `home` into the air, to its guest and back.
    private static func toasting(_ seat: Int, from home: CGPoint, _ set: StageSet) -> (place: CGPoint, turn: Double) {
        let (sips, puts) = (theyDrink + thirst[seat], theyPut + thirst[seat])
        let late = 0.07 * Double(seat)
        let order = CGFloat(seat) - 1.5
        let chair = CGPoint(x: LaidTable.seats[seat] - 68, y: -192)
        let raised = CGPoint(x: LaidTable.seats[seat] * 0.62, y: clinkHeight + 16)
        let meets = set.ease(clinks - 0.22, clinks) - set.ease(clinks + 0.4, clinks + 0.65)
        let back = set.ease(puts - 0.1, puts + 0.35)
        // Up beside the hat first.
        let side: CGFloat = home.x < LaidTable.seats[seat] ? -18 : 18
        let aside = home.x + side * set.ease(rises + late, rises + late + 0.15)
        let up = CGPoint(
            x: aside + (raised.x - aside) * set.ease(rises + late + 0.25, rises + late + 0.5),
            y: home.y + (raised.y - home.y) * set.ease(rises + late, rises + late + 0.42))
        let place = up.mixed(with: CGPoint(x: order * 25, y: clinkHeight), by: meets)
            .mixed(with: chair, by: set.ease(clinks + 0.45, theyDrink))
            .mixed(with: home, by: back)
        let drinks = set.ease(sips, sips + 0.25) - set.ease(puts - 0.3, puts - 0.05)
        return (place, 0.3 * (order > 0 ? 1 : -1) * meets + 1.15 * drinks)
    }

    private static func glass(_ seat: Int, _ set: StageSet, _ context: GraphicsContext) {
        var place = glassSpot(seat, set)
        var turn = 0.0
        let jump = set.progress(lands, lands + 0.75)
        if jump > 0 {
            // The cloth leaves from under it.
            place.y -= 16 * abs(sin(.pi * 2 * jump)) * (1 - jump)
            turn = 0.42 * sin(jump * 15 + Double(seat)) * (1 - jump)
        }
        if set.time >= rises { (place, turn) = toasting(seat, from: place, set) }
        // They are bigger up there, where nobody holds them.
        let size = 1 + 0.55 * (set.ease(rises, rises + 0.4) - set.ease(theyPut, theyPut + 0.4))
        var glass = context
        glass.translateBy(x: place.x, y: place.y)
        glass.scaleBy(x: size, y: size)
        glass.translateBy(x: 0, y: -Drinks.grip)
        glass.rotate(by: .radians(turn))
        glass.translateBy(x: 0, y: Drinks.grip)
        Drinks.glass(full: full(seat, set), in: glass)
    }

    private static func plate(_ seat: Int, _ set: StageSet, _ context: GraphicsContext) {
        let jump = set.progress(lands, lands + 0.5)
        var plate = context
        plate.translateBy(
            x: LaidTable.seats[seat], y: LaidTable.top + 2 - 9 * abs(sin(.pi * 2 * jump)) * (1 - jump))
        LaidTable.plate(in: plate)
    }

    /// The champagne wants out again.
    private static func bubbles(_ pose: Butler.Pose, _ set: StageSet, _ context: GraphicsContext) {
        let mouth = pose.onStage(CGPoint(x: 48, y: -112))
        for hiccup in hiccups {
            for index in 0..<5 {
                let age = set.time - hiccup - 0.08 - 0.05 * Double(index)
                guard age > 0, age < 0.7 else { continue }
                let drift = (pose.isLeft ? -1 : 1) * CGFloat(14 + 13 * index)
                context.ball(
                    mouth.x + drift * (1 - exp(-4 * age)), mouth.y - 130 * age,
                    (3.5 + 3 * scatter(index, 81)) * (1 - age / 0.7) + 1.5, Drinks.sparkling, outline: 1.2)
            }
        }
    }

    // MARK: Asleep

    private static func snore(_ pose: Butler.Pose, _ set: StageSet, _ context: GraphicsContext) {
        for index in 0..<10 {
            let age = set.time - wantsItsHat + 0.1 - 0.85 * Double(index)
            let born = set.time - age
            // Not while the hat comes by.
            let isFree = born > hasItsHat && born < givesHatBack - 1.3 || born > givesHatBack + 0.6
            guard age > 0, age < 1.7, isFree else { continue }
            var letter = context
            letter.translateBy(x: pose.place.x - 262 - 34 * age + 7 * sin(age * 5), y: -44 - 24 * age)
            // Nobody snores backwards when the show runs the other way.
            letter.scaleBy(x: (set.isMirrored ? -1 : 1) * (0.9 + 0.5 * age), y: 0.9 + 0.5 * age)
            letter.opacity = 1 - StageSet.progress(1.2, 1.7, at: age)
            letter.tube(.line([(-7, -8), (7, -8), (-7, 8), (7, 8)]), 3.4, Paint.snow, edge: 7)
        }
    }
}
