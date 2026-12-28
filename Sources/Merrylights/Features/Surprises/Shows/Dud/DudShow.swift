import MerryCore
import SwiftUI

/// A penguin lights a rocket and takes cover. Nothing happens. It has a look, knocks, kicks, and carries the thing off
/// under its flipper. That is when the rocket changes its mind.
enum DudShow: SurpriseShow {
    static let stills = [(name: "dud", time: 9.4), (name: "dud-2", time: 14.1), (name: "dud-3", time: 17.2)]

    static func emblem(_ box: GraphicsContext) {
        var rocket = box
        rocket.translateBy(x: 30, y: 45)
        rocket.rotate(by: .degrees(16))
        rocket.scaleBy(x: 0.27, y: 0.27)
        DudRocket.draw(burnt: 0.4, wilt: 0.75, in: rocket)
        for (x, y, radius) in [(18.0, 51.0, 5.0), (11, 45, 4), (15, 37, 3)] {
            box.fill(.circle(x, y, radius), with: .color(Paint.shade))
            box.ink(.circle(x, y, radius), 1)
        }
    }

    // MARK: Timing

    static let arrives = 1.6
    static let plants = 2.0
    static let clinks = 2.65
    static let strikes = 3.05
    static let burns = 3.6
    static let flees = 3.75
    static let hides = 4.5
    static let isBurnt = 5.35
    static let fizzles = 6.25
    static let peeks = 7.35
    static let sneaks = 7.75
    static let looks = 8.5
    static let sighs = 9.2
    static let swings = 9.55
    static let kicks = 9.9
    static let topples = 10.4
    static let shrugs = 10.85
    static let fetches = 11.3
    static let lifts = 11.8
    static let trudges = 12.2
    static let smells = 12.8
    static let launches = 13.5
    static let bursts = 15.2
    static let opens = 15.95
    static let lands = 18.7
    static let hatLands = 19.65
    static let unveils = 20.2
    static let leaves = 20.95
    static let coughs = 21.5
    static let hurries = 22.4

    static let scale: CGFloat = 1.65
    static let scarf = Paint.cranberry

    // MARK: Places

    private static func bottleX(_ set: StageSet) -> CGFloat { set.size.width * 0.42 }
    /// Where the penguin works on the rocket.
    static func workX(_ set: StageSet) -> CGFloat { bottleX(set) - 138 }
    static func shelterX(_ set: StageSet) -> CGFloat { max(70, bottleX(set) - 370) }
    /// Where it picks the rocket up, and where it has carried it when it goes off.
    static func pickX(_ set: StageSet) -> CGFloat { bottleX(set) + 130 }
    static func launchX(_ set: StageSet) -> CGFloat { bottleX(set) + 240 }

    static func burstCenter(_ set: StageSet) -> CGPoint {
        CGPoint(x: set.size.width * 0.42, y: max(170, set.size.height * 0.3))
    }

    static func fishReach(_ set: StageSet) -> CGFloat { min(set.size.width * 0.26, set.size.height * 0.29, 330) }

    // MARK: Garland

    static func effects(_ set: StageSet) -> GarlandEffects {
        var effects = GarlandEffects()
        // The burst blows the charms apart.
        guard (bursts..<bursts + 0.3).contains(set.time) else { return effects }
        for side in [-1.0, 1] {
            effects.pushes.append(
                .init(
                    center: CGPoint(x: set.x(burstCenter(set).x + side * 150), y: StageSet.garlandHeight), reach: 330,
                    strength: (set.isMirrored ? 1 : -1) * side * 80))
        }
        return effects
    }

    // MARK: Sky

    static func addSky(_ set: StageSet, to batch: inout SpriteBatch) {
        let jet = SparkJet(
            start: launches, end: bursts, rate: 700, swells: 0.25, fades: 0.2, life: 0.8, speed: 300, spread: 0.4,
            trail: 0.14, light: 0.6,
            gravity: 160, salt: 880, colors: [SparkJet.gold, SparkJet.silver, SparkJet.gold])
        jet.add(set, to: &batch) { time in
            let flight = flight(at: time, set)
            let angle = flight.heading + .pi
            return (
                CGPoint(x: set.x(flight.place.x), y: flight.place.y), set.isMirrored ? .pi - angle : angle
            )
        }
        let center = burstCenter(set)
        FishBurst(
            center: CGPoint(x: set.x(center.x), y: center.y), reach: fishReach(set), age: set.time - bursts,
            isMirrored: set.isMirrored
        ).add(to: &batch)
    }

    // MARK: Show

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let stage = set.mirrored(context)
        let time = set.time
        if time < plants { bottle(set, stage) }
        // Behind the penguin, or in its flippers.
        let isInHand = time < clinks || time > topples
        if !isInHand { rocket(set, stage) }
        if time > topples { fuseSmoke(set, stage) }
        if (launches..<bursts).contains(time) { exhaust(set, stage) }
        let actor = actor(set)
        penguin(actor, set, stage) { body in
            guard isInHand, time < bursts else { return }
            if time < plants { carriedRocket(set, body) } else { rocket(set, stage) }
        }
        if time >= plants { bottle(set, stage) }
        fire(set, stage)
        fizzle(set, stage)
        thud(set, stage)
        if time > bursts {
            parachute(set, actor, stage)
            lastStar(set, stage)
        }
        // The bang covers how the penguin gets off the rocket. The sparks fly on through it.
        let early = 0.12
        Cloud.fire.puff(
            from: burstMiddle(set, at: time), age: time - bursts + early, life: 0.62, count: 40, reach: 150, size: 70,
            salt: 901, in: stage)
        stage.impactStars(at: burstMiddle(set), age: time - bursts, count: 22, reach: 330)
    }

    // MARK: Rocket

    /// The nozzle of the rocket and the way it points, where 0 is up.
    typealias Spot = (place: CGPoint, angle: Double)

    /// How far the bottle with the rocket has fallen over, in radians.
    static func toppling(at time: Double) -> Double {
        if time < kicks {
            // A clink when the rocket goes in, and a knock or two.
            return [clinks, looks + 0.35, looks + 0.6].map { hit in
                time > hit ? 0.05 * exp(-(time - hit) * 8) * sin((time - hit) * 30) : 0
            }.reduce(0, +)
        }
        let fall = StageSet.progress(kicks, topples, at: time)
        let bounce = time > topples ? 0.1 * abs(sin((time - topples) * 13)) * exp(-(time - topples) * 6) : 0
        return .pi / 2 * (0.25 * fall + 0.75 * pow(fall, 3)) - bounce
    }

    static func standing(at time: Double, _ set: StageSet) -> Spot {
        let lean = toppling(at: time)
        // It turns over the edge of the foot of the bottle.
        let foot = CGPoint(x: bottleX(set) + 23, y: set.ground)
        let arm = CGPoint(x: -23, y: -DudRocket.nozzleHeight)
        return (
            // The fins keep the rocket off the ground.
            CGPoint(
                x: foot.x + arm.x * cos(lean) - arm.y * sin(lean),
                y: foot.y + arm.x * sin(lean) + arm.y * cos(lean) - 14 * sin(lean)),
            lean
        )
    }

    static func rocketSpot(_ set: StageSet) -> Spot {
        let time = set.time
        if time < clinks {
            // Up over the bottle, and in.
            let way = set.progress(plants, clinks)
            let over = StageSet.ease(0, 0.6, at: way)
            let from = CGPoint(x: workX(set) - 20 * scale, y: set.ground - (24 + Penguin.standHeight) * scale)
            var place = from.mixed(with: standing(at: 0, set).place, by: over)
            place.y -= 96 * over * (1 - StageSet.ease(0.68, 1, at: way))
            return (place, -0.55 * (1 - over))
        }
        if time < lifts { return standing(at: time, set) }
        if time < launches {
            // It is heavy, so it comes up late.
            let up = StageSet.ease(lifts + 0.05, lifts + 0.4, at: time)
            let (from, to) = (standing(at: time, set), carriedSpot(set, carryingBody(set)))
            return (from.place.mixed(with: to.place, by: up), from.angle + (to.angle - from.angle) * up)
        }
        let flight = flight(at: time, set)
        return (flight.place, flight.heading + .pi / 2)
    }

    private static func burntFuse(at time: Double) -> Double { StageSet.progress(burns, isBurnt, at: time) }

    /// The tip hangs its head after the fizzle.
    private static func wilt(_ set: StageSet) -> Double {
        let age = set.time - fizzles - 0.8
        guard age > 0 else { return 0 }
        let hangs = 1.9 * (1 - exp(-age * 4) * cos(age * 7))
        // It jumps up again and wobbles when the rocket is ready after all.
        let since = set.time - (smells + 0.32)
        return since > 0 ? hangs * exp(-since * 9) * cos(since * 24) : hangs
    }

    /// It swells as if it meant it, and then nothing.
    private static func strain(_ set: StageSet) -> Double {
        set.ease(isBurnt, isBurnt + 0.3) * (1 - set.ease(isBurnt + 0.42, isBurnt + 0.5))
            + 1.7 * set.ease(bursts - 0.3, bursts)
    }

    private static func drawRocket(_ set: StageSet, in context: GraphicsContext) {
        let strain = strain(set)
        var rocket = context
        rocket.scaleBy(x: 1 + 0.24 * strain, y: 1 - 0.09 * strain)
        DudRocket.draw(burnt: burntFuse(at: set.time), wilt: wilt(set), in: rocket)
    }

    private static func rocket(_ set: StageSet, _ context: GraphicsContext) {
        let spot = rocketSpot(set)
        let strain = strain(set)
        var rocket = context
        rocket.translateBy(x: spot.place.x + 3.5 * strain * sin(set.time * 47), y: spot.place.y)
        rocket.rotate(by: .radians(spot.angle))
        drawRocket(set, in: rocket)
    }

    /// Where the nozzle is when the penguin carries the rocket off, measured from the middle of its body.
    private static let tucked = CGPoint(x: -32, y: 14)

    private static func tuckedNozzle(_ body: Actor) -> CGPoint {
        let (cosine, sine) = (cos(body.angle) * scale, sin(body.angle) * scale)
        let (x, y) = (tucked.x, (tucked.y - Penguin.standHeight) * body.stretch)
        return CGPoint(x: body.place.x + x * cosine - y * sine, y: body.place.y + x * sine + y * cosine)
    }

    /// The rocket under the flipper of the penguin that carries it. It gets ready to go off by itself.
    static func carriedSpot(_ set: StageSet, _ body: Actor) -> Spot {
        let wakes = set.ease(launches - 0.35, launches - 0.05)
        let shakes = 2.6 * wakes * sin(set.time * 43)
        let nozzle = tuckedNozzle(body)
        let level = flight(at: launches, set).heading + .pi / 2
        let sloping = .pi / 2 - 0.2 + body.angle
        return (
            CGPoint(x: nozzle.x, y: nozzle.y + shakes),
            sloping + (level - sloping) * wakes
        )
    }

    /// The rocket in the flipper on the way in, in the coordinates of the penguin.
    private static func carriedRocket(_ set: StageSet, _ penguin: GraphicsContext) {
        var rocket = penguin
        rocket.translateBy(x: -20, y: -24)
        rocket.rotate(by: .radians(-0.55))
        rocket.scaleBy(x: 1 / scale, y: 1 / scale)
        drawRocket(set, in: rocket)
    }

    private static func bottle(_ set: StageSet, _ context: GraphicsContext) {
        let time = set.time
        var bottle = context
        if time < plants {
            let down = set.ease(arrives, plants)
            let x = walkingIn(at: time, set) + 74
            bottle.translateBy(
                x: x + (bottleX(set) - x) * down, y: set.ground - 34 * (1 - down) - abs(sin(time * 10)) * 5 * (1 - down)
            )
        } else if time > launches {
            // The rocket blows it away.
            let age = time - launches
            guard age < 2 else { return }
            bottle.translateBy(
                x: bottleX(set) + 40 - set.size.width * 0.5 * age,
                y: set.ground - 26 - 90 * abs(sin(age * 6)) * exp(-age * 1.5))
            bottle.rotate(by: .radians(.pi / 2 - age * 13))
            bottle.translateBy(x: 0, y: 44)
        } else {
            let lean = toppling(at: time)
            bottle.translateBy(x: bottleX(set) + 23, y: set.ground)
            bottle.rotate(by: .radians(lean))
            bottle.translateBy(x: -23, y: 0)
        }
        DudRocket.drawBottle(in: bottle)
    }

    // MARK: Flight

    /// Where the nozzle is after the rocket went off, and where the rocket points, where 0 is to the right. It takes a run
    /// along the ground, pulls up at the side and comes back over the top.
    static func flight(at time: Double, _ set: StageSet) -> (place: CGPoint, heading: Double) {
        let way = pow(StageSet.progress(launches, bursts, at: time), 1.35)
        let start = tuckedNozzle(carryingBody(set.at(launches)))
        let end = burstCenter(set)
        let width = set.size.width
        let pulls = CGPoint(x: width * 1.06, y: set.ground - 40)
        let turns = CGPoint(x: width * 1.02, y: end.y - set.size.height * 0.22)
        let left = 1 - way
        func blend(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
            left * left * left * a + 3 * left * left * way * b + 3 * left * way * way * c + way * way * way * d
        }
        func slope(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
            left * left * (b - a) + 2 * left * way * (c - b) + way * way * (d - c)
        }
        return (
            CGPoint(x: blend(start.x, pulls.x, turns.x, end.x), y: blend(start.y, pulls.y, turns.y, end.y)),
            atan2(slope(start.y, pulls.y, turns.y, end.y), slope(start.x, pulls.x, turns.x, end.x))
        )
    }

    // MARK: Fire and smoke

    private static func fire(_ set: StageSet, _ context: GraphicsContext) {
        let nozzle = standing(at: 0, set).place
        BurningFuse.draw(set, in: context, scale: 0.9, smokes: false) { time in
            guard time >= burns, time < isBurnt else { return nil }
            let spot = DudRocket.fuse(burntFuse(at: time))
            return CGPoint(x: nozzle.x + spot.x, y: nozzle.y + spot.y)
        }
        // Nobody asked for this one.
        BurningFuse.draw(
            set, in: context,
            strength: sin(set.progress(winks, winks + wink) * .pi) + set.ease(smells - 0.75, smells)
                * (1 - set.ease(launches, launches + 0.2)),
            smokes: false
        ) { smoulder(at: $0, set) }
        if (strikes..<burns + 0.4).contains(set.time) { match(set, context) }
    }

    /// It glows for a moment while the penguin looks at you, so you know before it does.
    private static let winks = shrugs + 0.02
    private static let wink = 0.5

    /// Where the rocket smoulders on the way out, by itself.
    private static func smoulder(at time: Double, _ set: StageSet) -> CGPoint? {
        guard (winks..<winks + wink).contains(time) || (smells - 0.75..<launches + 0.2).contains(time) else {
            return nil
        }
        return rocketSpot(set.at(time)).place
    }

    /// Its smoke rises behind the penguin, which needs its face.
    private static func fuseSmoke(_ set: StageSet, _ context: GraphicsContext) {
        BurningFuse.smoke(set, in: context, rate: 60, life: 0.9) { smoulder(at: $0, set) }
    }

    /// The smoke behind the rocket, and the big puff where it goes off.
    private static func exhaust(_ set: StageSet, _ context: GraphicsContext) {
        BurningFuse.smoke(set, in: context, rate: 70, life: 1.1, scale: 2.6) { time in
            time > launches && time < bursts ? flight(at: time, set).place : nil
        }
        Cloud.smoke.puff(
            from: tuckedNozzle(carryingBody(set.at(launches))), age: set.time - launches, life: 1.1, count: 26,
            reach: 120,
            size: 30, salt: 905, angles: (.pi * 0.85)...(.pi * 1.4), in: context)
    }

    /// A puff. Then a star that falls out of the rocket. And last, the tip hangs its head.
    private static func fizzle(_ set: StageSet, _ context: GraphicsContext) {
        let nozzle = standing(at: 0, set).place
        Cloud.smoke.puff(
            from: CGPoint(x: nozzle.x, y: nozzle.y + 4), age: set.time - fizzles, life: 1.2, count: 22, reach: 96,
            size: 20, salt: 891, angles: (.pi * -0.05)...(.pi * 1.05), in: context)
        let age = set.time - fizzles - 0.35
        guard age > 0, age < 2.2 else { return }
        // It hops twice, has a look around and goes out.
        let falls = 0.42
        let way = min(1, age / 1.1)
        let depth = set.ground - 24 - nozzle.y
        let hop = 60 * abs(sin((age - falls) * 8)) * exp(-(age - falls) * 3.4)
        var star = context
        star.opacity *= 1 - StageSet.ease(1.7, 2.2, at: age)
        star.translateBy(
            x: nozzle.x + 16 + 120 * way, y: nozzle.y + (age < falls ? depth * pow(age / falls, 2) : depth - hop))
        star.rotate(by: .radians(2 * .pi * way))
        DudRocket.drawStar(in: star)
    }

    /// The hat had one more star in it. This one doesn't want to stay behind.
    private static func lastStar(_ set: StageSet, _ context: GraphicsContext) {
        let age = set.time - coughs
        guard age > 0 else { return }
        let falls = 0.55
        let from = hatTip(set)
        let depth = set.ground - 24 - from.y
        let tossed = min(1, age / falls)
        // It looks at you, and then after the penguin.
        let chase = set.progress(hurries + 0.15, set.duration)
        let hops = 5.0
        let height = age < falls ? depth * tossed * (1.9 * tossed - 0.9) : depth
        let hop = chase > 0 ? 105 * abs(sin(chase * hops * .pi)) : 34 * abs(sin(min(1, (age - falls) / 0.25) * .pi))
        let start = from.x - 160 * tossed
        var star = context
        star.translateBy(
            x: start + (set.size.width + 40 - start) * chase * (0.5 + 0.5 * chase),
            y: from.y + height - (age < falls ? 0 : hop))
        star.rotate(by: .radians(-2 * .pi * tossed + 0.3 * sin(chase * hops * 2 * .pi)))
        DudRocket.drawStar(turn: set.ease(hurries - 0.15, hurries), in: star)
    }

    private static func thud(_ set: StageSet, _ context: GraphicsContext) {
        context.impactStars(
            at: CGPoint(x: bottleX(set) - 26, y: set.ground - 46), age: set.time - kicks, count: 9, reach: 60)
        for (hit, x) in [(topples, bottleX(set) + 200), (lands, landingX(set))] {
            let age = set.time - hit
            guard age > 0, age < 0.7 else { continue }
            for puff in 0..<12 {
                let side: Double = puff.isMultiple(of: 2) ? 1 : -1
                let way = (30 + 80 * scatter(puff, 895)) * (1 - exp(-age * 6))
                context.fill(
                    .circle(x + side * way, set.ground - 6 - 22 * scatter(puff, 896) * age, 6 + 9 * scatter(puff, 897)),
                    with: .color(.white.opacity(0.85 * (1 - age / 0.7))))
            }
        }
    }

    private static func match(_ set: StageSet, _ context: GraphicsContext) {
        let fall = max(0, set.time - burns - 0.05)
        let tip = matchTip(set)
        var match = context
        match.opacity *= 1 - set.ease(burns + 0.2, burns + 0.4)
        match.translateBy(x: tip.x, y: tip.y + 520 * fall * fall)
        match.rotate(by: .radians(fall * 7))
        match.tube(.line([(-24, 7), (0, 0)]), 3.4, Paint.cookie, edge: 6.4)
        match.paint(.circle(1, 0, 4.6), Paint.cranberry, outline: 1.4)
        let flare = set.ease(strikes + 0.1, strikes + 0.25)
        guard fall == 0 else { return }
        match.glow(at: CGPoint(x: 2, y: -6), radius: 46, color: Paint.candleGlow, strength: 0.8 * flare)
        match.scaleBy(x: flare, y: flare * (1 + 0.08 * sin(set.time * 13)))
        match.paint(.blob([(0, 5), (-8, -4), (-2, -25), (4, -14), (8, -4)]), Paint.carrot, outline: 1.4)
        match.fill(.blob([(0, 3), (-4, -3), (-1, -13), (4, -3)]), with: .color(Paint.warm))
    }

    /// From next to the penguin to the loose end of the fuse.
    static func matchTip(_ set: StageSet) -> CGPoint {
        let nozzle = standing(at: 0, set).place
        let end = CGPoint(x: nozzle.x + DudRocket.fuseEnd.x, y: nozzle.y + DudRocket.fuseEnd.y + 6)
        return CGPoint(x: end.x - 26, y: end.y - 34).mixed(with: end, by: set.ease(strikes + 0.25, burns - 0.05))
    }
}
