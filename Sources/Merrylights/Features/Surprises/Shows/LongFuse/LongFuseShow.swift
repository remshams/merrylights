import MerryCore
import SwiftUI

/// A mouse with too much respect for fireworks lays a fuse around the whole screen to the box right beside it. Its spool
/// goes around first, then the spark comes back the same way, and in the end the mouse goes around too, in the wheel
/// that was in the box.
enum LongFuseShow: SurpriseShow {
    static let stills = [
        (name: "long-fuse", time: 7.6), (name: "long-fuse-2", time: 14.6), (name: "long-fuse-3", time: 22.3),
    ]

    static func emblem(_ box: GraphicsContext) {
        var crate = box
        crate.translateBy(x: 24, y: 58)
        crate.scaleBy(x: 0.27, y: 0.27)
        FuseCrate.drawFront(in: crate)
        crate.translateBy(x: 0, y: -FuseCrate.height)
        FuseCrate.drawLid(in: crate)
        let fuse = Path.curve([(46, 45), (57, 48), (58, 30), (48, 14), (30, 12), (16, 18)])
        cord(fuse, scale: 0.75, in: box)
        box.glow(at: CGPoint(x: 15, y: 18), radius: 17, color: Paint.candleGlow, strength: 1)
        box.paint(.star(15, 18, outer: 11, inner: 4, points: 8), Paint.gold, outline: 1)
        box.fill(.circle(15, 18, 3.4), with: .color(.white))
    }

    // MARK: Timing

    static let arrives = 1.35
    static let shoves = 1.7
    static let unwinds = 2.0
    static let isLaid = 3.85
    static let strikes = 4.25
    static let burns = 4.75
    static let peeks = 5.75
    static let relaxes = 6.25
    static let hops = 6.95
    static let sits = 7.35
    static let yawns = 8.25
    static let sleeps = 8.95
    static let isBurnt = 10.75
    /// When what is left of the fuse has fallen apart.
    static let isGone = isBurnt + 1
    static let wakes = 11.05
    static let looksDown = 11.4
    static let looksUp = 11.75
    static let swells = 12.2
    static let bursts = 12.8
    static let boards = 13.9
    static let creaks = 14.95
    static let drops = 15.65
    static let rolls = 16.1
    static let crashes = 18.7
    static let dives = 19.35
    static let slips = 20.2
    static let popsUp = 20.6
    static let cleans = 21.05
    static let cheers = 21.65
    static let bonks = 23.0
    static let runs = 23.75

    // MARK: Places

    static let mouseScale: CGFloat = 1.15
    /// How far left of the box the mouse stands, and how far left of it the loose end of the fuse is.
    static let mouseDistance: CGFloat = 146
    private static let wickDistance: CGFloat = 252

    static func boxX(_ set: StageSet) -> CGFloat { set.size.width / 2 }
    static func boxTop(_ set: StageSet) -> CGFloat { set.ground - FuseCrate.height }
    /// The top of the closed box.
    static func lidTop(_ set: StageSet) -> CGFloat { boxTop(set) - 17 }

    /// The box is pushed in from the left. In the end it runs off to the right.
    static func currentBoxX(at time: Double, _ set: StageSet) -> CGFloat {
        let start: CGFloat = -110
        let run = pow(StageSet.progress(runs, set.duration - 0.05, at: time), 1.5)
        return start + (boxX(set) - start) * (1 - pow(1 - StageSet.progress(0, arrives, at: time), 1.6))
            + (set.size.width / 2 + 130) * run
    }

    /// Where the fuse ends in the hole, from the middle of the box.
    private static let fuseEnd = FuseCrate.hole.x + 4

    static func route(_ set: StageSet) -> FuseRoute {
        FuseRoute(set, from: boxX(set) - wickDistance, to: boxX(set) + fuseEnd)
    }

    // MARK: Fuse

    /// The piece of the fuse from the hole to where the spool lands. It is off the spool from the start.
    private static let unwound = FuseRoute.riser + 40

    /// How much of the fuse the spool has left behind, from the box to the loose end.
    private static func laid(at time: Double) -> Double {
        let way = StageSet.progress(unwinds, isLaid, at: time)
        return 0.6 * way + 0.4 * StageSet.smooth(way)
    }

    /// How far the spark has come, from 0 to 1. It gets faster on the way.
    private static func burnt(at time: Double) -> Double {
        let way = StageSet.progress(burns, isBurnt, at: time)
        return way * (0.75 + 0.25 * way)
    }

    /// When the spark has come this far.
    private static func moment(burnt part: Double) -> Double {
        burns + (isBurnt - burns) * ((0.5625 + part).squareRoot() - 0.75) * 2
    }

    /// Where the spark was at a moment, or nil when it didn't burn.
    static func spark(at time: Double, _ route: FuseRoute) -> CGPoint? {
        guard time >= burns, time < isBurnt else { return nil }
        return route.point(at: burnt(at: time) * route.length)
    }

    /// The spark gets bigger when it comes near.
    static func sparkScale(_ set: StageSet) -> CGFloat { 1.8 + 0.8 * set.ease(isBurnt - 0.7, isBurnt) }

    /// The spool, from the lid of the box to the loose end.
    static func spool(at time: Double, _ set: StageSet, _ route: FuseRoute) -> CGPoint {
        let radius = FuseCrate.spoolRadius
        let distance = route.length - unwound
        func rolling(_ part: Double) -> CGPoint {
            let along = FuseRoute.wick + (distance - FuseRoute.wick) * (1 - part)
            // It is too big to follow every kink at a pin.
            let (last, here, next) = (
                route.point(at: max(FuseRoute.wick, along - 30)), route.point(at: along), route.point(at: along + 30)
            )
            let gap = hypot(next.x - last.x, next.y - last.y)
            // To the right of the way is the middle of the screen.
            return CGPoint(
                x: here.x - (next.y - last.y) / gap * radius, y: here.y + (next.x - last.x) / gap * radius)
        }
        guard time < unwinds else { return rolling(laid(at: time)) }
        let fall = StageSet.progress(shoves, unwinds, at: time)
        let from = CGPoint(x: currentBoxX(at: time, set), y: lidTop(set) - radius)
        let to = rolling(0)
        return CGPoint(x: from.x + (to.x - from.x) * fall, y: from.y + (to.y - from.y) * fall * fall)
    }

    static func cord(_ path: Path, scale: CGFloat = 1, in context: GraphicsContext) {
        context.ink(path, 7.4 * scale)
        context.ink(path, 4.4 * scale, Paint.snow)
        context.stroke(
            path, with: .color(Paint.cranberry),
            style: StrokeStyle(lineWidth: 4.4 * scale, dash: [8 * scale, 8 * scale]))
    }

    private static func drawFuse(_ set: StageSet, _ route: FuseRoute, _ context: GraphicsContext) {
        guard set.time > unwinds else {
            leash(set, route, context)
            return
        }
        guard set.time < isGone else { return }
        let length = route.length
        let laid = laid(at: set.time) * (length - unwound - FuseRoute.wick) + unwound
        var from = length - laid
        if set.time > isLaid { from = FuseRoute.wick * (1 - set.ease(isLaid, isLaid + 0.25)) }
        let burnt = burnt(at: set.time) * length
        from = max(from, burnt)
        for pin in route.pins where pin > from {
            let spot = route.point(at: pin)
            context.ball(spot.x, spot.y, 6.5, Paint.gold, outline: 1.6)
        }
        cord(route.path(from: from, to: length), in: context)
        // What is burnt is thin and black and falls apart.
        let ember: CGFloat = 210
        for piece in 0..<10 {
            let far = burnt - ember * CGFloat(piece + 1) / 10
            let near = burnt - ember * CGFloat(piece) / 10
            guard near > 0 else { break }
            let left = (1 - Double(piece) / 10) * (1 - set.ease(isBurnt, isGone))
            context.ink(
                route.path(from: max(0, far), to: near), 1.4 + 2.4 * left, Paint.ink.opacity(left))
        }
    }

    /// The end of the fuse is in the box from the start, so what is on the spool can only be a fuse. It drops to the
    /// ground with the spool.
    private static func leash(_ set: StageSet, _ route: FuseRoute, _ context: GraphicsContext) {
        let falls = set.progress(shoves, unwinds)
        let spool = spool(at: set.time, set, route)
        let edge = CGPoint(x: spool.x + FuseCrate.spoolRadius - 8, y: spool.y)
        let hole = CGPoint(x: currentBoxX(at: set.time, set) + fuseEnd, y: set.ground + FuseCrate.hole.y)
        let swing = 5 * sin(set.time * 10)
        let hanging = [
            edge, CGPoint(x: edge.x + 38, y: edge.y + 26), CGPoint(x: hole.x + 34 + swing, y: hole.y - 24),
            CGPoint(x: hole.x + 22 + swing, y: hole.y + 8), hole,
        ]
        let points = hanging.enumerated().map { index, point -> (CGFloat, CGFloat) in
            let lying = route.point(at: route.length - unwound * (1 - CGFloat(index) / 4))
            let place = point.mixed(with: lying, by: falls * falls)
            return (place.x, place.y)
        }
        // From the hole, like the fuse on the ground.
        cord(.curve(points.reversed()), in: context)
    }

    // MARK: Garland

    static func effects(_ set: StageSet) -> GarlandEffects {
        var effects = GarlandEffects()
        guard let garland = set.garland else { return effects }
        let route = route(set)
        let time = set.time
        // The mouse wants it dark, and the spark lights each charm again when it comes by.
        if time < burns { effects.power = 1 - set.ease(strikes - 0.2, burns) }
        if (burns..<isGone).contains(time) { effects.ownPower = relit(garland, set, route) }
        guard (unwinds..<crashes).contains(time) else { return effects }
        func push(at point: CGPoint, reach: CGFloat, strength: Double) {
            guard point.y < 160 else { return }
            effects.pushes.append(
                .init(
                    center: CGPoint(x: set.x(point.x), y: StageSet.garlandHeight), reach: reach,
                    strength: set.isMirrored ? -strength : strength))
        }
        if time < isLaid { push(at: spool(at: time, set, route), reach: 130, strength: 90) }
        if let spark = spark(at: time, route) { push(at: spark, reach: 110, strength: -45) }
        if time > rolls { push(at: wheel(at: time, set).center, reach: 260, strength: 190) }
        return effects
    }

    private static func relit(_ garland: GarlandLayout, _ set: StageSet, _ route: FuseRoute) -> [Int: Double] {
        garland.charms.reduce(into: [:]) { power, charm in
            let center = charm.center(size: garland.charmSize)
            let part = route.distance(passing: CGPoint(x: set.x(center.x), y: center.y)) / route.length
            let passes = moment(burnt: part)
            power[charm.order] = set.ease(passes, passes + 0.5)
        }
    }

    // MARK: Show

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let stage = set.mirrored(context)
        let time = set.time
        let route = route(set)
        drawFuse(set, route, stage)
        var crate = stage
        crate.translateBy(x: currentBoxX(at: time, set), y: set.ground - hopOfTheBox(set))
        if time > runs { feet(set, crate) }
        let jolt = joltOfTheBox(set)
        crate.rotate(by: .radians(0.05 * jolt))
        let bang = stretchOfTheBox(set)
        crate.scaleBy(x: 1 + 0.05 * abs(jolt) - 0.5 * bang, y: 1 - 0.07 * abs(jolt) + bang)
        if time >= bursts { inTheBox(set, route, crate, stage) }
        FuseCrate.drawFront(bulge: bulge(set), in: crate)
        FuseCrate.drawHole(in: crate)
        if time > isBurnt, time < bursts { hole(set, stage) }
        if time >= boards {
            wheel(set, stage) {
                if time < crashes { mouse(set, route, stage) }
            }
        }
        lid(set, crate, stage)
        spool(set, route, stage)
        if time < boards || (crashes..<dives).contains(time) { mouse(set, route, stage) }
        stage.impactStars(
            at: CGPoint(x: boxX(set) - mouseDistance - 30, y: set.ground - 60), age: time - isLaid, count: 8, reach: 60)
        if time > strikes, time < burns + 0.35 { match(set, stage) }
        burningEnd(set, stage) { spark(at: $0, route) }
        stage.impactStars(
            at: CGPoint(x: boxX(set) - FuseCrate.width / 2, y: set.ground - 60), age: time - crashes, count: 12,
            reach: 110)
        if time > sleeps, time < wakes { snores(set, stage) }
    }

    /// The spark on its way around the screen, with its smoke.
    static func burningEnd(_ set: StageSet, _ context: GraphicsContext, place: (Double) -> CGPoint?) {
        let scale = sparkScale(set)
        Cloud.smoke.trail(set, in: context, rate: 60, life: 0.9, scale: 0.8 * scale, place: place)
        BurningFuse.draw(set, in: context, scale: scale, place: place)
    }

    /// What is behind the front of the box: the fountains, the wheel until it is up, the smoke, and in the end the mouse.
    private static func inTheBox(
        _ set: StageSet, _ route: FuseRoute, _ crate: GraphicsContext, _ stage: GraphicsContext
    ) {
        FuseCrate.drawInside(in: crate)
        // Nothing hangs out of the bottom of the box.
        var inside = stage
        inside.clip(to: .box(-200, -400, set.size.width + 400, set.ground + 396 - hopOfTheBox(set)))
        if set.time < bang {
            fountains(set, inside)
            leftover(set, inside)
        }
        if set.time < rolls + 0.4 { post(set, inside) }
        if set.time < boards { wheel(set, inside) {} }
        let top = CGPoint(x: boxX(set), y: boxTop(set) + 10)
        Cloud.smoke.puff(
            from: top, age: set.time - bursts, life: 1.5, count: 46, reach: 270, size: 40, salt: 871,
            angles: -(.pi * 0.95)...(-(.pi * 0.05)), in: inside)
        inside.impactStars(at: top, age: set.time - bursts, count: 18, reach: 330)
        guard set.time >= dives else { return }
        escape(set, inside)
        Cloud.soot.puff(
            from: top, age: set.time - bang, life: 1.4, count: 46, reach: 250, size: 40, salt: 876,
            angles: -(.pi)...0, in: inside)
        inside.impactStars(at: top, age: set.time - bang, count: 16, reach: 300)
        if set.time < bonks + 0.25 { mouse(set, route, inside) }
        sparkler(set, inside)
    }

    // MARK: Box

    /// When the box swells and trembles once more.
    private static let strains = slips - 0.35
    /// When the last rocket goes off in the box.
    static let bang = slips + 0.12
    /// When that rocket bursts over the box.
    static let blooms = bang + 1.0

    /// How far the box swells before it bursts, from 0 to 1. It takes a breath in between.
    static func bulge(_ set: StageSet) -> Double {
        // And once more, with the mouse and the last rocket in it.
        if set.time > dives, set.time < bang { return 0.8 * set.ease(strains, bang) }
        guard set.time < bursts else { return 0 }
        return 0.45 * set.ease(swells, swells + 0.18) + 0.55 * set.ease(bursts - 0.24, bursts)
    }

    /// The bang in the box makes it long and thin for a moment, and then flat.
    private static func stretchOfTheBox(_ set: StageSet) -> Double {
        let age = set.time - bang
        return age > 0 ? 0.34 * exp(-age * 6) * cos(age * 15) : 0
    }

    /// The hole that the spark went into smokes a little.
    private static func hole(_ set: StageSet, _ context: GraphicsContext) {
        let hole = CGPoint(x: boxX(set) + FuseCrate.hole.x + 7, y: set.ground + FuseCrate.hole.y - 6)
        Cloud.smoke.trail(set, in: context, rate: 7, life: 1.2, scale: 1.5) { time in
            time > isBurnt && time < swells ? hole : nil
        }
    }

    /// One rocket didn't go off with the others. It takes its time, and then the mouse comes back.
    private static func leftover(_ set: StageSet, _ context: GraphicsContext) {
        guard set.time > drops else { return }
        let up = set.ease(drops, drops + 0.3) * (1 - 0.65 * set.ease(dives, dives + 0.12))
        let foot = CGPoint(x: boxX(set) + 6, y: boxTop(set) + 70 * (1 - up))
        let burnt = set.progress(rolls, dives)
        func spark(_ time: Double) -> CGPoint? {
            guard time > rolls else { return nil }
            return CGPoint(x: foot.x + 42 - 16 * burnt, y: foot.y - 66 + 40 * burnt)
        }
        Cloud.smoke.trail(set, in: context, rate: 24, life: 1, scale: 0.9, place: spark)
        var rocket = context
        rocket.translateBy(x: foot.x, y: foot.y)
        rocket.rotate(by: .radians(0.12))
        FuseCrate.drawRocket(in: rocket)
        BurningFuse.draw(
            set, in: context, strength: set.ease(rolls, rolls + 0.4), scale: 1.2, place: spark)
    }

    private static func escape(_ set: StageSet, _ context: GraphicsContext) {
        Cloud.smoke.trail(set, in: context, rate: 60, life: 0.9, scale: 1.6) { time in
            time > bang && time < blooms ? escaping(at: time, set).place : nil
        }
        guard set.time > bang, set.time < blooms else { return }
        let (place, angle) = escaping(at: set.time, set)
        var rocket = context
        rocket.translateBy(x: place.x, y: place.y)
        rocket.rotate(by: .radians(angle))
        FuseCrate.drawRocket(hasFuse: false, in: rocket)
    }

    /// The box gets a bump from the mouse and trembles before it opens. Then the wheel, the last rocket and the lid hit
    /// it.
    private static func joltOfTheBox(_ set: StageSet) -> Double {
        let hits = [shoves, bursts, crashes, bang, bonks + 0.12].map { hit -> Double in
            let age = set.time - hit
            return age > 0 ? exp(-age * 7) * cos(age * 22) : 0
        }
        let shakes = set.time < bursts ? set.ease(swells, bursts) : set.time < bang ? set.ease(strains, bang) : 0
        let rumble = 0.8 * shakes * sin(set.time * 41)
        return hits.reduce(rumble, +)
    }

    /// Somebody in there gets up and carries it.
    private static func hopOfTheBox(_ set: StageSet) -> CGFloat {
        // The bang lifts it off the ground.
        46 * sin(set.progress(bang, bang + 0.3) * .pi) + 20 * set.ease(runs - 0.25, runs) + 7
            * abs(sin((set.time - runs) * 22))
            * set.ease(runs, runs + 0.05)
    }

    /// The feet under the box when it runs, from the bottom of the box.
    private static func feet(_ set: StageSet, _ crate: GraphicsContext) {
        let step = (set.time - runs) * 22
        for side in [-1.0, 1] {
            let phase = step + (side > 0 ? 0 : .pi)
            let foot = CGPoint(x: side * 17 + 20 * sin(phase), y: hopOfTheBox(set) - 7 - 11 * max(0, cos(phase)))
            Mouse.drawFoot(from: CGPoint(x: side * 15, y: -10), to: foot, in: crate)
        }
    }

    private static func fountains(_ set: StageSet, _ context: GraphicsContext) {
        for side in [-1.0, 1] {
            let foot = tube(side, set)
            var tube = context
            tube.translateBy(x: foot.x, y: foot.y)
            tube.rotate(by: .radians(side * lean))
            FuseCrate.drawTube(in: tube, side < 0 ? Paint.pine : Color(hex: 0x7A4BC2))
            Cloud.smoke.trail(set, in: context, rate: 14, life: 1.1) { time in
                guard time > drops + 0.3, time < crashes else { return nil }
                let foot = Self.tube(side, set.at(time))
                return CGPoint(x: foot.x + side * 11, y: foot.y - 46)
            }
        }
    }

    /// When the post of the wheel cracks before it breaks. Each time the wheel sinks a bit.
    static let cracks = [creaks, creaks + 0.4]

    private static func chips(at crack: CGPoint, age: Double, _ context: GraphicsContext) {
        guard age > 0, age < 0.9 else { return }
        for chip in 0..<6 {
            let side: Double = chip.isMultiple(of: 2) ? 1 : -1
            var piece = context
            piece.translateBy(
                x: crack.x + side * (20 + (260 + 200 * scatter(chip, 881)) * age),
                y: crack.y - (180 + 220 * scatter(chip, 882)) * age + 900 * age * age)
            piece.rotate(by: .radians(side * age * 14 + Double(chip)))
            piece.tube(.line([(-9, 0), (9, 0)]), 5, Paint.cookie, edge: 8.4)
        }
    }

    /// The post of the wheel. It bends more and more, until it breaks.
    private static func post(_ set: StageSet, _ context: GraphicsContext) {
        let foot = CGPoint(x: boxX(set), y: boxTop(set) + 14)
        let top = wheel(at: min(set.time, drops), set).center
        // The middle stays behind.
        let bend = (top.x - foot.x) * 0.35
        let crack = CGPoint(x: foot.x + bend * 0.4, y: (foot.y + top.y) / 2)
        if set.time < drops {
            context.tube(
                .curve([(foot.x, foot.y), (crack.x, crack.y), (top.x, top.y)]), 9, Paint.cookie, edge: 13)
            // It creaks, and splinters.
            if set.time > creaks {
                context.ink(
                    .line([
                        (crack.x - 8, crack.y - 7), (crack.x + 1, crack.y - 1), (crack.x - 3, crack.y + 3),
                        (crack.x + 8, crack.y + 8),
                    ]), 2.4)
            }
        } else {
            brokenPost(set, from: foot, to: top, context)
        }
        for creak in cracks {
            context.impactStars(at: crack, age: set.time - creak, count: 6, reach: 60)
            chips(at: crack, age: set.time - creak, context)
        }
    }

    /// The stump sinks into the box and the rest flies off.
    private static func brokenPost(
        _ set: StageSet, from foot: CGPoint, to top: CGPoint, _ context: GraphicsContext
    ) {
        let age = set.time - drops
        let middle = (foot.y + top.y) / 2
        let sinks = 90 * set.ease(drops + 0.25, rolls)
        context.tube(
            .line([(foot.x, foot.y + sinks), (foot.x - 3, middle + 22 + sinks), (foot.x + 5, middle + 8 + sinks)]), 9,
            Paint.cookie, edge: 13)
        var piece = context
        piece.translateBy(x: foot.x - 160 * age, y: middle - 40 - 260 * age + 900 * age * age)
        piece.rotate(by: .radians(-9 * age))
        piece.tube(.line([(0, -34), (0, 34)]), 9, Paint.cookie, edge: 13)
        context.impactStars(at: CGPoint(x: foot.x, y: middle), age: age, count: 9, reach: 70)
    }

    /// How far the lid is lifted by what swells in there.
    static func rise(_ set: StageSet) -> CGFloat {
        20 * bulge(set) + 6 * abs(sin(set.time * 26)) * set.ease(swells, bursts)
    }

    /// The lid lies on the box until it flies off. What goes up comes down again, and the mouse has forgotten about it.
    private static func lid(_ set: StageSet, _ crate: GraphicsContext, _ stage: GraphicsContext) {
        guard set.time > bursts else {
            var lid = crate
            lid.translateBy(x: 0, y: -FuseCrate.height - rise(set))
            FuseCrate.drawLid(in: lid)
            return
        }
        let up = set.time - bursts
        // Until it is out of the widest screen, or back on the ground.
        if up < 2.6 {
            var lid = stage
            lid.translateBy(x: boxX(set) + 900 * up, y: boxTop(set) - 20 - 950 * up + 420 * up * up)
            lid.rotate(by: .radians(up * 9))
            FuseCrate.drawLid(in: lid)
        }
        let falls = 0.45
        guard set.time > bonks - falls else { return }
        guard set.time > bonks else {
            var lid = stage
            let left = (bonks - set.time) / falls
            lid.translateBy(
                x: boxX(set), y: set.ground - headHeight - (set.ground - headHeight + 40) * left * (2 - left))
            lid.rotate(by: .radians(-3 * left))
            FuseCrate.drawLid(in: lid)
            return
        }
        stage.impactStars(
            at: CGPoint(x: boxX(set), y: set.ground - headHeight), age: set.time - bonks, count: 10, reach: 90)
        // The hand with the sparkler keeps it from closing.
        var lid = crate
        let down = set.ease(bonks, bonks + 0.14)
        lid.translateBy(x: 0, y: -headHeight + (headHeight - FuseCrate.height - 5) * down)
        lid.rotate(by: .radians(-0.07 * down))
        FuseCrate.drawLid(in: lid)
    }

    /// How high the head of the mouse is when it stands in the box.
    private static let headHeight: CGFloat = 200

    private static func spool(_ set: StageSet, _ route: FuseRoute, _ context: GraphicsContext) {
        let time = set.time
        guard time < isLaid + 0.8 else { return }
        var point = spool(at: time, set, route)
        // The empty spool bounces off the mouse and rolls out on the left.
        let gone = pow(set.progress(isLaid, isLaid + 0.8), 1.3)
        let way = (point.x + 60) * gone
        point.x -= way
        point.y -= 60 * abs(sin(pow(gone, 0.6) * 2.5 * .pi)) * (1 - gone)
        var reel = context
        reel.translateBy(x: point.x, y: point.y)
        reel.rotate(by: .radians(laid(at: time) * route.length / FuseCrate.spoolRadius - way / FuseCrate.spoolRadius))
        FuseCrate.drawSpool(wound: 1 - laid(at: time), blur: set.ease(unwinds, unwinds + 0.15), in: reel)
    }

    private static func snores(_ set: StageSet, _ context: GraphicsContext) {
        let life = 2.1
        for (index, born, age) in set.emissions(rate: 1.7, life: life) where born > sleeps && born < isBurnt - 0.3 {
            let way = age / life
            var letter = context
            letter.opacity *= min(1, 6 * way) * (1 - StageSet.ease(0.7, 1, at: way))
            letter.translateBy(
                x: boxX(set) + 74 + 74 * way + 8 * sin(way * 6 + Double(index)), y: boxTop(set) - 120 - 150 * way)
            letter.rotate(by: .radians(0.2 * sin(way * 5 + Double(index))))
            let size = 9 + 17 * way
            // A letter is never mirrored.
            letter.scaleBy(x: set.isMirrored ? -size : size, y: size)
            let shape = Path.line([(-0.9, -1), (0.9, -1), (-0.9, 1), (0.9, 1)])
            letter.ink(shape, 1.05)
            letter.ink(shape, 0.6, Paint.frost.lighter(0.35))
        }
    }
}
