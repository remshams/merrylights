import MerryCore
import SwiftUI

/// What the penguin does with the rocket, and the rocket with the penguin.
extension DudShow {
    struct Actor {
        /// Where its feet are.
        var place: CGPoint
        var angle = 0.0
        var stretch = 1.0
        var pose = Penguin.Pose()

        /// On the way to another pose. The face changes at once.
        func mixed(with other: Actor, by way: Double) -> Actor {
            func mix(_ from: Double, _ to: Double) -> Double { from + (to - from) * way }
            func mix(_ from: CGPoint?, _ to: CGPoint?, _ hanging: CGPoint, _ side: Double) -> CGPoint? {
                if from == nil, to == nil { return nil }
                func hangs(_ flap: Double) -> CGPoint { CGPoint(x: hanging.x, y: hanging.y + side * flap) }
                return (from ?? hangs(pose.flap)).mixed(with: to ?? hangs(other.pose.flap), by: way)
            }
            var mixed = other
            mixed.place = place.mixed(with: other.place, by: way)
            mixed.angle = mix(angle, other.angle)
            mixed.stretch = mix(stretch, other.stretch)
            mixed.pose.headTilt = mix(pose.headTilt, other.pose.headTilt)
            mixed.pose.flap = mix(pose.flap, other.pose.flap)
            mixed.pose.step = mix(pose.step, other.pose.step)
            mixed.pose.kick = mix(pose.kick, other.pose.kick)
            mixed.pose.leftFlipper = mix(pose.leftFlipper, other.pose.leftFlipper, hanging.left, -1)
            mixed.pose.rightFlipper = mix(pose.rightFlipper, other.pose.rightFlipper, hanging.right, 1)
            return mixed
        }
    }

    static func penguin(
        _ actor: Actor, _ set: StageSet, _ context: GraphicsContext, held: (GraphicsContext) -> Void
    ) {
        guard actor.place.x < set.size.width + 120 else { return }
        Penguin.standing(scarf: scarf, pose: actor.pose, in: body(of: actor, in: context), held: held)
    }

    /// `context` with its origin in the middle of the penguin.
    private static func body(of actor: Actor, in context: GraphicsContext) -> GraphicsContext {
        var body = context
        body.translateBy(x: actor.place.x, y: actor.place.y)
        body.rotate(by: .radians(actor.angle))
        body.scaleBy(x: scale, y: scale * actor.stretch)
        body.translateBy(x: 0, y: -Penguin.standHeight)
        return body
    }

    /// Where a pose follows on another one. It takes the penguin a moment to change.
    private static let changes = [
        arrives, strikes, flees, hides, sneaks, looks, sighs, swings, topples - 0.15, smells, hurries,
    ]

    static func actor(_ set: StageSet) -> Actor {
        let now = scene(set)
        guard let change = changes.last(where: { $0 <= set.time }), set.time < change + 0.12 else { return now }
        return scene(set.at(change - 0.001)).mixed(with: now, by: set.ease(change, change + 0.12))
    }

    private static func scene(_ set: StageSet) -> Actor {
        switch set.time {
        case ..<strikes: arriving(set)
        case ..<sneaks: lighting(set)
        case ..<swings: inspecting(set)
        case ..<fetches: kicking(set)
        case ..<launches: carrying(set)
        case ..<bursts: riding(set)
        case ..<lands: floating(set)
        default: landed(set)
        }
    }

    /// Flippers that hang down.
    static let hanging = (left: CGPoint(x: -44, y: 16), right: CGPoint(x: 44, y: 16))
    /// Flippers over the head.
    private static let covering = (left: CGPoint(x: -17, y: -64), right: CGPoint(x: 17, y: -64))
    /// Where the flippers hold the rocket, measured from its nozzle.
    private static let grips: (left: CGFloat, right: CGFloat) = (-20, -98)

    /// Where it stands to look at the rocket.
    private static func besideX(_ set: StageSet) -> CGFloat { workX(set) + 32 }

    private static func waddle(_ actor: inout Actor, at pace: Double, amount: Double = 1) {
        actor.pose.step = sin(pace) * amount
        actor.pose.flap = sin(pace) * 10 * amount
        actor.angle = sin(pace) * 0.09 * amount
        actor.place.y -= abs(sin(pace)) * 6 * amount
    }

    static func walkingIn(at time: Double, _ set: StageSet) -> CGFloat {
        let way = StageSet.progress(0, arrives, at: time)
        return -130 + (workX(set) + 130) * (1 - pow(1 - way, 1.3))
    }

    /// A place on the rocket, `down` from its nozzle, in the coordinates of the body of a penguin.
    private static func place(on rocket: Spot, _ down: CGFloat, for actor: Actor) -> CGPoint {
        let spot = CGPoint(x: rocket.place.x - sin(rocket.angle) * down, y: rocket.place.y + cos(rocket.angle) * down)
        let (x, y) = (spot.x - actor.place.x, spot.y - actor.place.y)
        let (cosine, sine) = (cos(actor.angle), sin(actor.angle))
        return CGPoint(
            x: (x * cosine + y * sine) / scale,
            y: (y * cosine - x * sine) / (scale * actor.stretch) + Penguin.standHeight)
    }

    /// Puts the middle of the body at `center`.
    private static func place(_ actor: inout Actor, middle center: CGPoint) {
        let height = Penguin.standHeight * scale * actor.stretch
        actor.place = CGPoint(x: center.x - sin(actor.angle) * height, y: center.y + cos(actor.angle) * height)
    }

    /// In with the bottle and the rocket, and a proud look when it stands.
    private static func arriving(_ set: StageSet) -> Actor {
        let time = set.time
        var actor = Actor(place: CGPoint(x: walkingIn(at: time, set), y: set.ground))
        if time < arrives { waddle(&actor, at: time * 11) }
        if time < plants {
            let down = set.ease(arrives, plants)
            actor.pose.leftFlipper = CGPoint(x: -6, y: 4)
            actor.pose.rightFlipper = CGPoint(x: 44 + 10 * down, y: 0 + 8 * down)
        } else if time < clinks {
            // It holds the stick until the rocket stands.
            let lets = set.ease(clinks - 0.16, clinks)
            let reach = set.ease(plants, plants + 0.35) * (1 - lets)
            actor.place.x += 52 * reach
            actor.stretch = 1 + 0.07 * reach
            let spot = rocketSpot(set)
            let stick = place(on: spot, 34, for: actor)
            let grab = set.ease(plants, plants + 0.12)
            actor.pose.leftFlipper = CGPoint(x: -6, y: 4).mixed(with: CGPoint(x: -46, y: 6), by: grab)
                .mixed(with: hanging.left, by: lets)
            actor.pose.rightFlipper = CGPoint(x: 54, y: 8).mixed(with: stick, by: grab)
                .mixed(with: hanging.right, by: lets)
            actor.pose.gaze = -0.6
        } else {
            actor.pose.turn = 0
            actor.pose.eyes = .happy
            actor.pose.beak = 0.5
            actor.stretch = 1 + 0.04 * sin(set.progress(clinks, strikes) * .pi)
        }
        return actor
    }

    /// Lights it, runs, and covers its head.
    private static func lighting(_ set: StageSet) -> Actor {
        let time = set.time
        var actor = Actor(place: CGPoint(x: workX(set), y: set.ground))
        if time < flees {
            let tip = matchTip(set)
            // The end of the match in the coordinates of the body.
            actor.pose.rightFlipper = CGPoint(
                x: (tip.x - 22 - actor.place.x) / scale, y: (tip.y + 7 - set.ground) / scale + Penguin.standHeight)
            actor.angle = 0.06 * set.ease(strikes + 0.2, burns)
            actor.pose.eyes = time < burns ? .open : .wide
            return actor
        }
        let run = set.progress(flees, hides)
        actor.place.x += (shelterX(set) - workX(set)) * run
        if time < hides {
            waddle(&actor, at: time * 24)
            actor.angle -= 0.14
            actor.pose.turn = -1
            actor.pose.eyes = .wide
            actor.pose.beak = 0.8
            actor.pose.leftFlipper = CGPoint(x: -52, y: -34 + 8 * sin(time * 30))
            actor.pose.rightFlipper = CGPoint(x: 52, y: -34 - 8 * sin(time * 30))
            return actor
        }
        let duck = set.ease(hides, hides + 0.18)
        let peek = set.ease(peeks, peeks + 0.25)
        actor.stretch = 1 - 0.2 * duck + 0.12 * peek
        actor.pose.turn = -1 + 2 * peek
        actor.pose.eyes = time < peeks ? .shut : .open
        actor.pose.leftFlipper = covering.left
        actor.pose.rightFlipper = covering.right.mixed(with: CGPoint(x: 42, y: 2), by: peek)
        actor.pose.headTilt = 0.1 * duck
        // It shivers until it finds out that there is no reason to.
        actor.place.x +=
            (1.6 + 1.6 * set.ease(isBurnt, fizzles)) * sin(time * 50) * duck * (1 - set.ease(fizzles, fizzles + 0.3))
        // A blink. Is that it?
        if (peeks + 0.4..<peeks + 0.52).contains(time) { actor.pose.eyes = .happy }
        return actor
    }

    /// Back on tiptoe, a long look, a knock, and a look at you.
    private static func inspecting(_ set: StageSet) -> Actor {
        let time = set.time
        var actor = Actor(place: CGPoint(x: shelterX(set), y: set.ground))
        // Each step stops, so it is as slow as it is careful.
        let steps = 5.0
        let way = set.progress(sneaks, looks) * steps
        let step = way.rounded(.down) + StageSet.ease(0.15, 0.85, at: way - way.rounded(.down))
        actor.place.x += (besideX(set) - shelterX(set)) * step / steps
        if time < looks {
            actor.pose.step = sin(step * .pi)
            actor.place.y -= 9 * abs(sin(step * .pi))
            actor.angle = 0.1
            actor.stretch = 1.04
            actor.pose.eyes = .wide
            actor.pose.leftFlipper = CGPoint(x: -44, y: -18)
            actor.pose.rightFlipper = CGPoint(x: 44, y: -22)
            return actor
        }
        guard time < sighs else {
            actor.pose.turn = 0
            actor.pose.eyes = .bored
            actor.pose.headTilt = 0.08 * set.ease(sighs + 0.1, sighs + 0.35)
            return actor
        }
        let lean = set.ease(looks, looks + 0.25)
        let knock = max(0, sin((time - looks - 0.25) * 25)) * ((looks + 0.25..<looks + 0.75).contains(time) ? 1 : 0)
        actor.angle = 0.1 + 0.12 * lean * (1 - set.ease(sighs - 0.2, sighs))
        actor.pose.headTilt = 0.22 * lean
        actor.pose.rightFlipper = CGPoint(x: 44 + 9 * knock, y: -20)
        actor.pose.eyes = .wide
        actor.pose.gaze = -0.5
        return actor
    }

    /// One good kick, a moment of panic, and a shrug.
    private static func kicking(_ set: StageSet) -> Actor {
        let time = set.time
        var actor = Actor(place: CGPoint(x: besideX(set), y: set.ground))
        if time < topples - 0.15 {
            let back = set.ease(swings, kicks - 0.09)
            let hit = set.ease(kicks - 0.09, kicks)
            let rest = set.ease(kicks + 0.12, topples - 0.15)
            actor.pose.kick = (-0.75 * back * (1 - hit) + 1.25 * hit) * (1 - rest)
            actor.angle = (0.16 * back * (1 - hit) - 0.22 * hit) * (1 - rest)
            // Take that.
            actor.pose.eyes = time < kicks + 0.12 ? .bored : .happy
            actor.pose.leftFlipper = CGPoint(x: -48, y: -12)
            actor.pose.rightFlipper = CGPoint(x: 46, y: -16)
            return actor
        }
        if time < shrugs {
            let cower = set.ease(topples - 0.15, topples) * (1 - set.ease(shrugs - 0.2, shrugs))
            actor.stretch = 1 - 0.18 * cower
            actor.pose.eyes = time < shrugs - 0.25 ? .shut : .open
            actor.pose.leftFlipper = hanging.left.mixed(with: covering.left, by: cower)
            actor.pose.rightFlipper = hanging.right.mixed(with: covering.right, by: cower)
            return actor
        }
        let shrug = set.ease(shrugs, shrugs + 0.15) * (1 - set.ease(fetches - 0.2, fetches))
        actor.pose.turn = 0
        actor.pose.eyes = .bored
        actor.pose.leftFlipper = hanging.left.mixed(with: CGPoint(x: -56, y: -26), by: shrug)
        actor.pose.rightFlipper = hanging.right.mixed(with: CGPoint(x: 56, y: -26), by: shrug)
        actor.pose.headTilt = -0.16 * shrug
        return actor
    }

    /// Moves the flippers from hanging down to where they hold the rocket.
    private static func hold(_ actor: inout Actor, _ rocket: Spot, by amount: Double) {
        actor.pose.leftFlipper = hanging.left.mixed(with: place(on: rocket, grips.left, for: actor), by: amount)
        actor.pose.rightFlipper = hanging.right.mixed(with: place(on: rocket, grips.right, for: actor), by: amount)
    }

    /// It picks the rocket up and trots off. Something smells funny.
    private static func carrying(_ set: StageSet) -> Actor {
        let time = set.time
        var actor = carryingBody(set)
        guard time > lifts - 0.2 else { return actor }
        hold(&actor, rocketSpot(set), by: set.ease(lifts - 0.2, lifts))
        actor.pose.eyes = time < lifts + 0.4 ? .shut : .bored
        guard time > smells else { return actor }
        actor.pose.turn = time < smells + 0.3 ? -1 : 0
        actor.pose.eyes = .wide
        actor.pose.beak = 0.9 * set.ease(smells + 0.28, smells + 0.36)
        actor.pose.gaze = time < smells + 0.3 ? 1 : 0
        return actor
    }

    /// The same without what depends on the rocket: it walks over, bends down, heaves, and leaves.
    static func carryingBody(_ set: StageSet) -> Actor {
        let time = set.time
        let trot = set.progress(trudges, smells)
        var actor = Actor(place: CGPoint(x: pickX(set) + (launchX(set) - pickX(set)) * trot, y: set.ground))
        let bends = set.ease(lifts - 0.22, lifts - 0.02)
        if time < lifts {
            let way = set.progress(fetches, lifts - 0.2)
            actor.place.x = besideX(set) + (pickX(set) - besideX(set)) * way
            waddle(&actor, at: time * 15, amount: 1 - set.ease(lifts - 0.3, lifts - 0.2))
        }
        // Down, and up with a lean to the back, because it is heavy.
        let heaves = set.ease(lifts + 0.05, lifts + 0.3)
        let settles = set.ease(lifts + 0.3, trudges)
        actor.angle += 0.42 * bends * (1 - heaves) - 0.13 * heaves * (1 - settles)
        actor.stretch = 1 - 0.2 * bends * (1 - heaves) + 0.07 * heaves * (1 - settles)
        if time > trudges, time < smells {
            waddle(
                &actor, at: time * 8.5,
                amount: set.ease(trudges, trudges + 0.15) * (1 - set.ease(smells - 0.15, smells)))
            actor.pose.headTilt = 0.2 * set.ease(trudges, trudges + 0.3)
        }
        // It braces itself.
        let braces = set.ease(launches - 0.3, launches)
        actor.angle -= recoil * braces
        actor.stretch -= crouch * braces
        return actor
    }

    private static let recoil = 0.2
    private static let crouch = 0.16

    // MARK: Flight

    /// The rocket pulls it off its feet, and it holds on.
    private static func riding(_ set: StageSet) -> Actor {
        let time = set.time
        let flight = flight(at: time, set)
        let part = set.progress(launches, bursts)
        // From beside the rocket to far behind it, and then it climbs on top. Measured along the rocket and up from it.
        let pulled = set.ease(launches, launches + 0.18)
        let climbs = StageSet.ease(0.4, 0.58, at: part)
        func blend(_ carries: Double, _ trails: Double, _ rides: Double) -> Double {
            let there = carries + (trails - carries) * pulled
            return there + (rides - there) * climbs
        }
        let (along, up) = (blend(48, -72, 46), blend(29.5, 30, 56))
        let heading = flight.heading * StageSet.ease(0, 0.6, at: pulled)
        let center = CGPoint(
            x: flight.place.x + cos(heading) * along + sin(heading) * up,
            y: flight.place.y + sin(heading) * along - cos(heading) * up)
        // It streams behind like a flag, as long as it only holds on.
        let flutter = (0.16 * (1 - climbs) + 0.06) * sin(time * 25) * pulled
        var actor = Actor(place: .zero, angle: heading + blend(-recoil, 1.5, 1.05) + flutter)
        actor.stretch = blend(1 - crouch, 1.2, 1.08)
        place(&actor, middle: center)
        let rocket = (place: flight.place, angle: flight.heading + .pi / 2)
        // It slides down to the stick, and climbs up again.
        let slips = min(pulled, 1 - climbs)
        actor.pose.leftFlipper = place(on: rocket, grips.left + (4 - grips.left) * slips, for: actor)
        actor.pose.rightFlipper = place(on: rocket, grips.right + (-10 - grips.right) * slips, for: actor)
        actor.pose.step = sin(time * 31)
        switch part {
        case ..<0.56:
            actor.pose.turn = 0
            actor.pose.eyes = .wide
            actor.pose.beak = 1
        case ..<0.78:
            // Well, this isn't bad at all.
            actor.pose.eyes = .happy
            actor.pose.beak = 0.7
        default:
            actor.pose.turn = 0
            actor.pose.eyes = .wide
            actor.pose.gaze = 1
            actor.pose.beak = 0.6
        }
        return actor
    }

    /// The middle of the penguin and the rocket on the last bit of the way to the bang, and where it goes off.
    static func burstMiddle(_ set: StageSet, at time: Double = bursts) -> CGPoint {
        let center = flight(at: time, set).place
        return CGPoint(x: center.x - 55, y: center.y + 45)
    }

    static func landingX(_ set: StageSet) -> CGFloat { set.size.width * 0.74 }

    /// Out of the bang, tumbling, until the parachute opens. Then it can look at the fish.
    private static func floating(_ set: StageSet) -> Actor {
        // The bang hides it for a moment. Then it is thrown out.
        let hidden = 0.1
        let age = max(0, set.time - bursts - hidden)
        let start = burstMiddle(set)
        let height = set.ground - Penguin.standHeight * scale - start.y
        let falls = opens - bursts - hidden
        let glides = set.progress(opens, lands)
        // A jerk when the parachute opens.
        let jerk = 26 * sin(min(1, glides * 7) * .pi)
        let drop = 0.4 * pow(min(1, age / falls), 2) + 0.6 * glides
        let calm = 1 - set.ease(lands - 0.4, lands)
        let sway = sin((set.time - opens) * 2.6) * calm * (glides > 0 ? 1 : 0)
        let center = CGPoint(
            x: start.x + (landingX(set) - start.x) * (1 - pow(1 - StageSet.progress(0, falls * 1.25, at: age), 2))
                + 46 * sway,
            y: start.y + height * drop - 70 * sin(min(1, age / falls) * .pi) - jerk)
        var actor = Actor(place: .zero)
        let tumble = 1 - StageSet.ease(0, falls, at: age)
        actor.angle = -2.2 * tumble + 0.2 * cos((set.time - opens) * 2.6) * calm * (1 - tumble)
        place(&actor, middle: center)
        actor.pose.soot = 1
        let hangs = set.ease(opens, opens + 0.2)
        let flap = 26 * sin(set.time * 34) * (1 - hangs)
        actor.pose.leftFlipper = CGPoint(x: -54 + 18 * hangs, y: -26 - 36 * hangs + flap)
        actor.pose.rightFlipper = CGPoint(x: 54 - 18 * hangs, y: -26 - 36 * hangs - flap)
        // It pulls the cord, and the jerk takes its flipper up.
        let cord = CGPoint(x: 8, y: -14)
            .mixed(with: CGPoint(x: 62, y: -30), by: set.ease(opens - 0.14, opens - 0.04))
        let pulls = set.ease(opens - 0.3, opens - 0.2) * (1 - set.ease(opens, opens + 0.15))
        actor.pose.rightFlipper = actor.pose.rightFlipper?.mixed(with: cord, by: pulls)
        actor.pose.step = 0.7 * sin(set.time * (glides > 0 ? 6 : 26))
        let since = set.time - opens
        if since < 0.3 {
            actor.pose.turn = 0
            actor.pose.eyes = .wide
            actor.pose.beak = 1
        } else if set.time < lands - 0.3 {
            // The fish is on its left. That is what was in there!
            let isProud = since > 1.2
            let proud = StageSet.ease(1.2, 1.4, at: since)
            actor.pose.turn = -0.8
            actor.pose.gaze = -1
            actor.pose.eyes = isProud ? .happy : .wide
            actor.pose.beak = isProud ? 0.8 : 0.35
            actor.pose.headTilt =
                (0.13 * sin((since - 1.2) * 9) * proud - 0.1 * StageSet.ease(0.3, 0.5, at: since) * (1 - proud))
                * (1 - set.ease(lands - 0.5, lands - 0.3))
        } else {
            actor.pose.gaze = 1
            actor.pose.eyes = .wide
        }
        return actor
    }

    /// The parachute falls over its head, and then the tip of the rocket, which makes a fine party hat.
    private static func landed(_ set: StageSet) -> Actor {
        let time = set.time
        var actor = Actor(place: CGPoint(x: landingX(set), y: set.ground))
        actor.pose.soot = 1
        actor.stretch = 1 - 0.18 * bounce(time - lands) - 0.2 * bounce(time - hatLands)
        let lets = set.ease(lands + 0.15, lands + 0.4)
        let unveil = unveiled(set)
        actor.pose.leftFlipper = CGPoint(x: -36, y: -62).mixed(with: hanging.left, by: lets)
            .mixed(with: CGPoint(x: -33, y: -56), by: unveil)
        actor.pose.rightFlipper = CGPoint(x: 36, y: -62).mixed(with: hanging.right, by: lets)
            .mixed(with: CGPoint(x: 33, y: -56), by: unveil)
        actor.pose.turn = 0
        actor.pose.eyes = time < lands + 0.3 ? .open : .bored
        guard time > leaves else { return actor }
        (actor.pose.leftFlipper, actor.pose.rightFlipper) = (nil, nil)
        // It waddles off, stops when the hat coughs, and then it is in a hurry.
        let stroll = min(110, (set.size.width - landingX(set)) * 0.35)
        actor.place.x += stroll * set.progress(leaves, coughs - 0.1)
        if time < hurries {
            waddle(&actor, at: (time - leaves) * 12, amount: 1 - set.ease(coughs - 0.25, coughs - 0.1))
            actor.stretch = 1 - 0.22 * bounce(time - coughs)
        } else {
            let run = set.progress(hurries, set.duration - 0.35)
            actor.place.x += (set.size.width + 125 - landingX(set) - stroll) * run * (0.6 + 0.4 * run)
            waddle(&actor, at: (time - hurries) * 21)
            actor.angle += 0.12
        }
        return actor
    }

    private static func bounce(_ age: Double) -> Double { age > 0 ? exp(-age * 7) * cos(age * 18) : 0 }

    /// How far it lifts the cloth to have a look at you, from 0 to 1.
    private static func unveiled(_ set: StageSet) -> Double {
        set.ease(unveils, unveils + 0.25) * (1 - set.ease(leaves - 0.22, leaves))
    }

    /// The parachute, and the cloth it is on the ground, with the hat.
    static func parachute(_ set: StageSet, _ actor: Actor, _ context: GraphicsContext) {
        guard set.time > opens - 0.12 else { return }
        let open = set.ease(opens - 0.12, opens + 0.25)
        let fallen = set.ease(lands + 0.05, lands + 0.45)
        let cloth = body(of: actor, in: context)
        let half = 6 + 70 * open - 40 * fallen
        // It unfolds above the head.
        let top = -98 - 62 * open + 68 * fallen
        let hem = -90 - 20 * open + 102 * fallen - 51 * unveiled(set)
        if fallen < 0.5 {
            for (side, hand) in [(-1.0, actor.pose.leftFlipper), (1, actor.pose.rightFlipper)] {
                guard let hand else { continue }
                cloth.ink(.line([(hand.x, hand.y), (side * half, hem)]), 1.8)
            }
        }
        let flutter = 2.5 * sin(set.time * 9)
        let shape = Path { path in
            path.move(to: CGPoint(x: -half, y: hem))
            path.addCurve(
                to: CGPoint(x: half, y: hem), control1: CGPoint(x: -half * 0.95, y: top - 14),
                control2: CGPoint(x: half * 0.95, y: top - 14))
            for part in 0..<4 {
                let right = half - half * CGFloat(part) / 2
                path.addQuadCurve(
                    to: CGPoint(x: right - half / 2, y: hem),
                    control: CGPoint(x: right - half / 4, y: hem - 9 + (part.isMultiple(of: 2) ? flutter : -flutter)))
            }
        }
        cloth.paint(shape, Paint.snow, outline: 0)
        var inside = cloth
        inside.clip(to: shape)
        for stripe in [-0.75, 0, 0.75] {
            inside.ink(
                .curve([
                    (stripe * half * 0.5, top - 10), (stripe * half * 1.05, (top + hem) / 2), (stripe * half, hem + 6),
                ]), 0.26 * half, Color(hex: 0x2D6BD8))
        }
        cloth.ink(shape, 1.5)
        hat(set, actor, cloth, context)
    }

    /// How high the hat sits above the middle of the penguin.
    private static let onHead: CGFloat = -83
    /// How big the tip of the rocket is on the penguin.
    private static let hatScale: CGFloat = 0.8

    /// Where the hat coughs up the last star.
    static func hatTip(_ set: StageSet) -> CGPoint {
        CGPoint(
            x: landed(set.at(coughs)).place.x + 10,
            y: set.ground + (onHead - Penguin.standHeight) * scale - 40)
    }

    /// The tip of the rocket comes down last.
    private static func hat(
        _ set: StageSet, _ actor: Actor, _ cloth: GraphicsContext, _ context: GraphicsContext
    ) {
        let falls = 0.85
        let head = actor.place.y + (onHead - Penguin.standHeight) * scale
        if set.time < hatLands {
            let left = (hatLands - set.time) / falls
            guard left < 1 else { return }
            var tip = context
            tip.translateBy(x: actor.place.x, y: head - (head + 60) * left * (2 - left))
            tip.rotate(by: .radians(-2.4 * left))
            tip.scaleBy(x: hatScale * scale, y: hatScale * scale)
            DudRocket.drawTip(wilt: 0, in: tip)
            return
        }
        let age = set.time - hatLands
        var tip = cloth
        tip.translateBy(x: 0, y: onHead)
        tip.rotate(by: .radians(-0.08))
        tip.scaleBy(x: hatScale, y: hatScale)
        // For a moment it looks smart.
        let droops = age - 0.3
        // It coughs once more, and one star was left.
        let since = set.time - coughs
        let cough = since > 0 ? exp(-since * 3) * cos(since * 9) : 0
        let wilt = droops > 0 ? 1.5 * (1 - exp(-droops * 5) * cos(droops * 11)) : 0
        DudRocket.drawTip(wilt: wilt * (1 - cough), in: tip)
        let end = hatTip(set)
        Cloud.smoke.puff(
            from: end, age: since, life: 0.9, count: 11, reach: 46, size: 13, salt: 921,
            angles: -(.pi)...0, in: context)
        context.impactStars(
            at: CGPoint(x: actor.place.x, y: head), age: age,
            count: 10,
            reach: 70)
    }
}
