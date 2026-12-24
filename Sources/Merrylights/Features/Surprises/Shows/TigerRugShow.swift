import MerryCore
import SwiftUI

/// A butler serves three glasses across a tiger rug. He trips over its head from both sides, clears it with a great leap,
/// and then falls over his own feet. The rug saves the glasses.
enum TigerRugShow: SurpriseShow {
    static let stills = [
        (name: "tiger-rug", time: 3.3), (name: "tiger-rug-leap", time: 14.25), (name: "tiger-rug-catch", time: 17.7),
    ]

    static func emblem(_ box: GraphicsContext) {
        var head = box
        head.translateBy(x: 32, y: 40)
        head.scaleBy(x: 0.52, y: 0.52)
        TigerRug.head(TigerRug.Pose(eyes: .crossed, tipsy: 1), head)
        var top = box
        top.translateBy(x: 32, y: 20)
        top.scaleBy(x: 0.42, y: 0.42)
        glass(in: top)
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let stage = set.mirrored(context)
        var rug = stage
        rug.translateBy(x: rugX(set), y: floor(set) + 170 * (1 - set.ease(0, 0.6)))
        TigerRug.draw(self.rug(set), in: rug)
        Butler.draw(butler(set), in: stage)
        tray(set, stage)
        tigersGlass(set, stage)
        let head = CGPoint(x: headX(set), y: floor(set) - 60)
        stage.impactStars(at: head, age: set.time - kick, count: 9, reach: 60)
        stage.impactStars(at: head, age: set.time - slip, count: 9, reach: 60)
        stage.impactStars(
            at: CGPoint(x: headX(set) + 230, y: floor(set) - 30), age: set.time - tangle - 0.35, count: 9, reach: 60)
    }

    // MARK: Moments

    /// He kicks the head on his way to the right.
    private static let kick = 3.0
    /// He slips on it on his way back.
    private static let slip = 7.6
    private static let peers = 11.6
    private static let tiptoes = 12.9
    private static let leaps = 13.9
    private static let lands = 14.6
    /// His own feet.
    private static let tangle = 15.9
    private static let crawlsOff = 18.5

    private static func floor(_ set: StageSet) -> CGFloat { set.ground - 28 }
    private static func headX(_ set: StageSet) -> CGFloat { set.size.width / 2 + TigerRug.headX }

    private static func rugX(_ set: StageSet) -> CGFloat {
        let home = set.size.width / 2
        return home - (home + 420) * pow(set.progress(crawlsOff, set.duration), 1.5)
    }

    // MARK: The butler

    private static func butler(_ set: StageSet) -> Butler.Pose {
        let (time, width, head) = (set.time, set.size.width, headX(set))
        var pose = Butler.Pose()
        pose.place.y = floor(set) - 2
        pose.mess = time < kick ? 0 : time < slip ? 1 : 2
        /// Walks from one point to another, and comes to a stop there if `stops`.
        func go(_ from: CGFloat, _ to: CGFloat, _ start: Double, _ end: Double, stops: Bool = false) {
            pose.place.x = from + (to - from) * set.progress(start, end)
            pose.walk(stride: 42, lift: 20, amount: stops ? 1 - set.ease(end - 0.15, end) : 1)
            pose.flap = 0.12 + 0.08 * sin(pose.place.x / 27)
            pose.lean = -0.05
            pose.nearHand.y += 3 * sin(pose.place.x / 27)
        }
        switch time {
        case ..<kick:
            go(-140, head - 74, 0.3, kick)
            pose.nod = -0.1
        case ..<5.2: stumble(&pose, set, from: head - 74)
        case ..<6.4:
            go(head + 256, width + 180, 5.2, 6.4)
        case ..<slip:
            pose.isLeft = true
            pose.place.x = width + 180 - (width + 120 - head) * set.progress(6.5, slip)
            pose.walk(stride: 66, lift: 34)
            (pose.lean, pose.flap) = (0.16, 0.55 + 0.15 * sin(time * 20))
        case ..<peers where time < 9.7:
            pose.isLeft = true
            pose.place.x = head + 60 - (head + 520) * pow(set.progress(slip, 9.6), 0.85)
            dive(&pose, set, from: slip)
            // This time he keeps hold of the tray.
            pose.nearHand = Butler.carrying.mixed(with: CGPoint(x: -34, y: -196), by: set.ease(slip, slip + 0.35))
        case ..<peers: go(-140, head - 400, 9.8, peers, stops: true)
        case ..<tiptoes: peer(&pose, set, at: head - 400)
        case ..<leaps:
            pose.place.x = head - 400 + 285 * set.progress(tiptoes, leaps)
            pose.hip = 108
            pose.walk(stride: 34, lift: 36, amount: set.ease(tiptoes, tiptoes + 0.15))
            (pose.lean, pose.mood, pose.gaze, pose.nod) = (0.2, .careful, CGPoint(x: 0.5, y: 0.9), 0.1)
        case ..<tangle: leap(&pose, set, from: head - 115)
        default:
            let slide = pow(set.progress(tangle, tangle + 1.7), 0.85)
            pose.place.x = head + 200 + (width - head + 60) * slide
            dive(&pose, set, from: tangle)
            pose.nearHand = Butler.carrying.mixed(
                with: CGPoint(x: -16 + 10 * sin(time * 17), y: -178), by: set.ease(tangle, tangle + 0.3))
        }
        return pose
    }

    /// Flies off his feet, waves his arms, runs after his own weight and is just in time for the tray.
    private static func stumble(_ pose: inout Butler.Pose, _ set: StageSet, from start: CGFloat) {
        let age = set.time - kick
        let flight = set.progress(kick, kick + 0.45)
        let fright = 1 - set.ease(kick + 0.9, kick + 1.4)
        pose.place.x = start + 330 * (1 - pow(1 - set.progress(kick, kick + 1.4), 2))
        pose.mood = age < 1.55 ? .shocked : .relieved
        pose.gaze = CGPoint(x: 0.3, y: -1)
        pose.lean = 0.75 * sin(.pi * set.progress(kick, kick + 1.1)) + 0.1 * sin(age * 9) * fright
        pose.flap = 0.9 * fright
        pose.nod = -0.35 * fright
        if flight < 1 {
            pose.angle = 0.35 * sin(.pi * flight)
            pose.place.y -= 46 * sin(.pi * flight)
            let kicked = sin(.pi * flight)
            pose.nearFoot = CGPoint(x: 9 - 80 * kicked, y: Butler.standing - 48 * kicked)
            pose.farFoot = CGPoint(x: -9 + 34 * kicked, y: Butler.standing - 14 * kicked)
        } else {
            pose.walk(stride: 40, lift: 34, amount: fright)
        }
        // He sinks under the last glass and breathes out.
        let catches = set.ease(kick + 0.65, kick + 0.93)
        let waving = age * 19
        let reach: CGFloat = 86
        pose.nearHand = CGPoint(
            x: Butler.shoulder.x + reach * cos(waving), y: Butler.shoulder.y + reach * sin(waving)
        ).mixed(with: Butler.carrying, by: catches)
        pose.farHand = CGPoint(
            x: Butler.shoulder.x - reach * cos(waving), y: Butler.shoulder.y - reach * sin(waving)
        ).mixed(with: Butler.behindTheBack, by: set.ease(kick + 1.2, kick + 1.5))
        pose.place.x += 7 * sin(age * 9) * catches * fright
    }

    /// Lands flat on his face and slides on.
    private static func dive(_ pose: inout Butler.Pose, _ set: StageSet, from start: Double) {
        let fall = set.ease(start, start + 0.38)
        let kicking = sin((set.time - start) * 15) * 16 * (1 - set.ease(start + 0.9, start + 1.5))
        pose.angle = 1.5 * fall
        pose.hip = Butler.standing + (25 - Butler.standing) * fall
        pose.place.y -= 62 * sin(.pi * set.progress(start, start + 0.38))
        pose.nearFoot = CGPoint(x: -4 + kicking, y: Butler.standing - 4)
        pose.farFoot = CGPoint(x: -4 - kicking, y: Butler.standing - 4)
        pose.nod = -0.95 * fall
        pose.farHand = Butler.behindTheBack.mixed(with: CGPoint(x: 14, y: -176), by: fall)
        pose.flap = 0.8 * fall
        (pose.mood, pose.gaze) = (.shocked, CGPoint(x: 0.4, y: -0.8))
    }

    /// Looks the rug over from its tail to its head.
    private static func peer(_ pose: inout Butler.Pose, _ set: StageSet, at place: CGFloat) {
        let bend = set.ease(peers, peers + 0.35)
        pose.place.x = place
        pose.mood = .careful
        pose.gaze = CGPoint(x: -0.5 + 1.4 * set.ease(peers + 0.5, peers + 1), y: 0.9)
        pose.lean = -0.05 + 0.35 * bend
        pose.nod = 0.22 * bend
        pose.nearHand = Butler.carrying.mixed(with: CGPoint(x: 88, y: -112), by: bend)
    }

    /// A leap for the ballet, and the pride that comes before the fall.
    private static func leap(_ pose: inout Butler.Pose, _ set: StageSet, from start: CGFloat) {
        let flight = set.progress(leaps, lands)
        let height = sin(.pi * flight)
        pose.place.x = start + 250 * flight
        pose.place.y -= 128 * height
        pose.flap = 0.8 * height
        if flight < 1 {
            pose.nearFoot = CGPoint(x: 9 + 84 * height, y: Butler.standing - 34 * height)
            pose.farFoot = CGPoint(x: -9 - 84 * height, y: Butler.standing - 34 * height)
            pose.farHand = Butler.behindTheBack.mixed(with: CGPoint(x: -78, y: -108), by: height)
            (pose.mood, pose.gaze) = (.careful, CGPoint(x: 0.2, y: 1))
            return
        }
        pose.hip = Butler.standing - 24 * sin(.pi * set.progress(lands, lands + 0.25))
        pose.nearFoot.y = pose.hip
        pose.farFoot.y = pose.hip
        let pride = set.ease(lands + 0.2, lands + 0.45) - set.ease(tangle - 0.35, tangle - 0.15)
        pose.mood = .smug
        pose.lean = -0.1 * pride
        pose.nod = -0.2 * pride
        // He twirls what is left of his moustache.
        let twirl = CGPoint(x: 52 + 4 * cos(set.time * 14), y: -112 + 4 * sin(set.time * 14))
        pose.farHand = Butler.behindTheBack.mixed(with: twirl, by: pride)
        guard set.time > tangle - 0.35 else { return }
        pose.place.x += 65 * set.progress(tangle - 0.35, tangle)
        pose.walk(stride: 34, lift: 16, amount: set.ease(tangle - 0.35, tangle - 0.25))
    }

    // MARK: The rug

    private static func rug(_ set: StageSet) -> TigerRug.Pose {
        let time = set.time
        var pose = TigerRug.Pose(time: time)
        for hit in [kick, slip] where time > hit {
            pose.squash += exp((hit - time) * 5) * cos((time - hit) * 20)
        }
        pose.gaze = CGPoint(x: max(-1, min(1, (butler(set).place.x - headX(set)) / 200)), y: -0.5)
        pose.eyes =
            switch time {
            case ..<kick: .dozing
            case ..<4.4: .wide
            case ..<6.6: .annoyed
            case ..<slip: .dozing
            case ..<8.5: .wide
            case ..<9.6: .crossed
            case ..<peers: .happy
            case ..<17.2: .wide
            case ..<18.3: .wink
            default: .happy
            }
        pose.tipsy = set.ease(9, 9.8)
        pose.tongue = set.ease(9.3, 9.6) - set.ease(10.4, 10.7)
        pose.tail = set.ease(tangle + 0.35, tangle + 0.75)
        // A hiccup throws the empty glass off.
        pose.headLift = 10 * set.ease(tangle, tangle + 0.4) + 9 * sin(.pi * set.progress(9.8, 10.1))
        pose.crawl = set.ease(crawlsOff, crawlsOff + 0.3)
        return pose
    }

    // MARK: The tray

    private static let glasses: [CGFloat] = [-30, 0, 30]

    /// When the tray or its glasses leave the hand, and when the tray is caught.
    private static let throwing: [(start: Double, end: Double)] = [(kick, 3.95), (slip, 8.3), (tangle, 17)]

    /// The tray with its glasses: on his hand, in the air and on the tail.
    private static func tray(_ set: StageSet, _ context: GraphicsContext) {
        let time = set.time
        let tail = CGPoint(
            x: rugX(set) + TigerRug.tailTop.x, y: floor(set) + TigerRug.tailTop.y - 18)
        let turn = throwing.lastIndex { time >= $0.start }
        let isLast = turn == throwing.count - 1
        func holder(at moment: Double) -> CGPoint { isLast ? tail : butler(set.at(moment)).tray }
        let start = turn.map { butler(set.at(throwing[$0].start - 0.001)).tray } ?? .zero
        let end = turn.map { throwing[$0].end } ?? 0

        // On the slip he holds on to the tray, and only the glasses fly.
        let isTrayThrown = turn != nil && turn != 1
        let way = isTrayThrown ? set.progress(turn.map { throwing[$0].start } ?? 0, end) : 1
        let place = way < 1 ? arc(start, holder(at: end), way, height: isLast ? 190 : 130) : holder(at: time)
        spinning(at: place, turns: way < 1 ? (isLast ? -way : way) : 0, context, plate)

        for (index, slot) in glasses.enumerated() {
            guard let turn else {
                spinning(at: CGPoint(x: place.x + slot, y: place.y - 2), turns: 0, context) { glass(in: $0) }
                continue
            }
            // The rug gets the last glass of the second round. The butler fetches a new one.
            let isForTheRug = turn == 1 && index == 2 && time < 9.7
            if isForTheRug, time >= sips { continue }
            let landing = end + 0.1 + 0.13 * Double(index)
            let way = set.progress(throwing[turn].start, landing)
            let goal =
                isForTheRug ? headTop(set) : holder(at: max(time, landing)).applying(.init(translationX: slot, y: -2))
            let from = CGPoint(x: start.x + slot, y: start.y - 2)
            spinning(
                at: way < 1 ? arc(from, goal, way, height: 190 + 50 * CGFloat(index)) : goal,
                turns: way < 1 ? [1, -2, 2][index] * way : 0, context
            ) { glass(in: $0) }
        }
    }

    private static func arc(_ from: CGPoint, _ to: CGPoint, _ way: Double, height: CGFloat) -> CGPoint {
        let point = from.mixed(with: to, by: way)
        return CGPoint(x: point.x, y: point.y - 4 * height * way * (1 - way))
    }

    /// Draws something that stands on `point` and turns around its middle.
    private static func spinning(
        at point: CGPoint, turns: Double, _ context: GraphicsContext, _ draw: (GraphicsContext) -> Void
    ) {
        var thing = context
        thing.translateBy(x: point.x, y: point.y - 20)
        thing.rotate(by: .radians(turns * 2 * .pi))
        thing.translateBy(x: 0, y: 20)
        draw(thing)
    }

    /// When the rug starts to drink.
    private static let sips = 9.1

    private static func headTop(_ set: StageSet) -> CGPoint { CGPoint(x: headX(set), y: floor(set) - 88) }

    /// The glass on the rug's head. It empties without help, until a hiccup throws it off.
    private static func tigersGlass(_ set: StageSet, _ context: GraphicsContext) {
        guard set.time >= sips, set.time < 10.3 else { return }
        let fall = set.progress(9.9, 10.3)
        var falling = context
        falling.translateBy(x: headTop(set).x + 90 * fall, y: headTop(set).y - 60 * sin(.pi * fall) + 130 * fall * fall)
        falling.rotate(by: .radians(fall * 4))
        glass(full: 1 - set.ease(sips, 9.7), in: falling)
    }

    /// The plate stands on the origin.
    private static func plate(in context: GraphicsContext) {
        context.paint(.oval(0, 2, 104, 13), Paint.shade, outline: 1.6)
        context.fill(.oval(0, 0.5, 86, 7), with: .color(Paint.snow))
    }

    private static func glass(full: Double = 1, in context: GraphicsContext) {
        context.paint(.oval(0, -2, 20, 5), Paint.ice, outline: 1.2)
        context.paint(.box(-1.5, -20, 3, 18), Paint.ice, outline: 1)
        let bowl = Path { path in
            path.move(to: CGPoint(x: -9, y: -48))
            path.addCurve(
                to: CGPoint(x: 9, y: -48), control1: CGPoint(x: -9, y: -10), control2: CGPoint(x: 9, y: -10))
            path.closeSubpath()
        }
        context.fill(bowl, with: .color(Paint.ice.opacity(0.7)))
        var wine = context
        wine.clip(to: bowl)
        wine.fill(.box(-10, -18 - 26 * full, 20, 40), with: .color(Paint.gold.lighter(0.15)))
        context.ink(bowl, 1.4)
        context.gloss(.box(-6, -44, 2.4, 14, round: 1), 0.8)
    }
}
