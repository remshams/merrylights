import MerryCore
import SwiftUI

/// What the mouse does with the box, the fuse and the wheel.
extension LongFuseShow {
    static func mouse(_ set: StageSet, _ route: FuseRoute, _ context: GraphicsContext) {
        let pose = pose(set, route)
        var mouse = context
        mouse.translateBy(x: pose.place.x, y: pose.place.y)
        mouse.rotate(by: .radians(pose.angle))
        mouse.scaleBy(x: mouseScale, y: mouseScale * pose.stretch)
        Mouse.draw(pose, in: mouse)
    }

    static func pose(_ set: StageSet, _ route: FuseRoute) -> Mouse.Pose {
        switch set.time {
        case ..<isLaid: layingPose(set, route)
        case ..<relaxes: lightingPose(set)
        case ..<isBurnt: waitingPose(set, route)
        case ..<bursts: wakingPose(set)
        case ..<crashes: flyingPose(set)
        case ...bang: divingPose(set)
        default: cheeringPose(set)
        }
    }

    /// Looks at a point from where the head is.
    private static func look(_ pose: inout Mouse.Pose, at point: CGPoint) {
        let head = CGPoint(x: pose.place.x, y: pose.place.y - 100 * mouseScale)
        let (x, y) = (point.x - head.x, point.y - head.y)
        let distance = max(1, hypot(x, y))
        pose.gaze = CGPoint(x: x / distance, y: y / distance)
    }

    private static func standing(_ set: StageSet) -> Mouse.Pose {
        var pose = Mouse.Pose()
        pose.place = CGPoint(x: currentBoxX(at: set.time, set) - mouseDistance, y: set.ground)
        pose.tail = set.time * 4
        return pose
    }

    /// The mouse pushes the box in, gives it a bump and watches the spool go around.
    private static func layingPose(_ set: StageSet, _ route: FuseRoute) -> Mouse.Pose {
        let time = set.time
        var pose = standing(set)
        let pushing = (left: CGPoint(x: 46, y: -62), right: CGPoint(x: 54, y: -46))
        if time < arrives {
            pose.stride = time * 15
            pose.pace = 12 * (1 - set.ease(arrives - 0.15, arrives))
            pose.angle = 0.17 * (1 - set.ease(arrives - 0.25, arrives))
            (pose.leftHand, pose.rightHand) = pushing
            pose.gaze.x = 0.9
            pose.mouth = .grin
        } else if time < unwinds {
            let back = set.ease(arrives + 0.1, shoves - 0.12) * (1 - set.ease(shoves - 0.12, shoves))
            let hit = set.ease(shoves - 0.12, shoves) * (1 - set.ease(shoves + 0.1, unwinds))
            pose.place.x += -26 * back + 14 * hit
            pose.angle = -0.2 * back + 0.2 * hit
            (pose.leftHand, pose.rightHand) = pushing
            pose.gaze.x = 0.9
            pose.mouth = .grin
        } else {
            look(&pose, at: spool(at: time, set, route))
            // On tiptoe while it is up there.
            pose.stretch = 1 + 0.05 * max(0, -pose.gaze.y)
            // It points out the way, and its foot taps.
            let lets = set.ease(unwinds, unwinds + 0.2)
            let points = lets * (1 - set.ease(isLaid - 0.25, isLaid))
            func hand(_ side: CGFloat) -> CGPoint {
                let isNear = pose.gaze.x * side > 0
                return (side < 0 ? Mouse.resting.left : Mouse.resting.right)
                    .mixed(
                        with: CGPoint(x: side * 20 + pose.gaze.x * 42, y: -60 + pose.gaze.y * 42),
                        by: isNear ? points * min(1, abs(pose.gaze.x) * 4) : 0)
            }
            pose.leftHand = pushing.left.mixed(with: hand(-1), by: lets)
            pose.rightHand = pushing.right.mixed(with: hand(1), by: lets)
        }
        return pose
    }

    private static let ears = (left: CGPoint(x: -44, y: -112), right: CGPoint(x: 44, y: -112))
    /// The hands up in the air when it jumps on the box.
    private static let tossed = (left: CGPoint(x: -52, y: -98), right: CGPoint(x: 52, y: -98))
    /// The hand that holds up the head.
    private static let chin = CGPoint(x: 31, y: -79)
    private static let striking = CGPoint(x: -52, y: -62)

    /// Goggles down, match, and then the fingers go into the ears.
    private static func lightingPose(_ set: StageSet) -> Mouse.Pose {
        let time = set.time
        var pose = standing(set)
        pose.gaze = CGPoint(x: -0.9, y: 0.4)
        pose.goggles = set.ease(isLaid + 0.12, isLaid + 0.35)
        let lift = set.ease(isLaid, isLaid + 0.12) * (1 - set.ease(isLaid + 0.35, strikes))
        let reach = set.ease(strikes - 0.1, burns - 0.15)
        let hide = set.ease(burns + 0.12, burns + 0.4)
        pose.leftHand = Mouse.resting.left.mixed(with: striking, by: reach).mixed(with: ears.left, by: hide)
        pose.rightHand = Mouse.resting.right.mixed(with: CGPoint(x: 24, y: -104), by: lift)
            .mixed(with: ears.right, by: hide)
        pose.angle = -0.1 * reach * (1 - hide)
        // The empty spool runs into it.
        let bump = time - isLaid
        pose.place.x += 26 * sin(min(1, bump * 4) * .pi)
        pose.angle += 0.3 * exp(-bump * 8) * sin(bump * 16)
        if time > burns + 0.12 {
            pose.eyes = time < peeks ? .squeezed : .peeking
            pose.gaze = CGPoint(x: time < peeks ? 0 : 0.5, y: 0)
            pose.mouth = .worry
            pose.stretch = 1 - 0.09 * hide + 0.012 * sin(time * 24) * (1 - set.ease(peeks, peeks + 0.2))
        }
        return pose
    }

    private static func seat(_ set: StageSet) -> CGPoint { CGPoint(x: boxX(set), y: lidTop(set)) }

    /// Nothing yet. The mouse follows the spark, gets bored, sits down on the box and falls asleep there.
    private static func waitingPose(_ set: StageSet, _ route: FuseRoute) -> Mouse.Pose {
        let time = set.time
        var pose = standing(set)
        pose.goggles = 1 - set.ease(relaxes + 0.1, relaxes + 0.35)
        look(&pose, at: spark(at: time, route) ?? seat(set))
        guard time > sits else {
            let down = set.ease(relaxes, relaxes + 0.3)
            let crouch = set.ease(hops - 0.2, hops - 0.04) * (1 - set.ease(hops - 0.04, hops + 0.06))
            let hop = set.progress(hops, sits)
            let arms = set.ease(hops - 0.04, hops + 0.08)
            pose.place = pose.place.mixed(with: seat(set), by: hop)
            pose.place.y -= 130 * sin(hop * .pi)
            pose.angle = 0.2 * sin(hop * 2 * .pi)
            pose.stretch = 1 - 0.09 * (1 - down) - 0.24 * crouch + 0.16 * sin(hop * .pi)
            pose.leftHand = ears.left.mixed(with: Mouse.resting.left, by: down)
                .mixed(with: CGPoint(x: -20, y: -22), by: crouch).mixed(with: tossed.left, by: arms)
            pose.rightHand = ears.right.mixed(with: Mouse.resting.right, by: down)
                .mixed(with: CGPoint(x: 20, y: -22), by: crouch).mixed(with: tossed.right, by: arms)
            // The feet are ready before it lands.
            pose.isSitting = hop > 0.45
            pose.dangle = 2
            if time > hops { pose.mouth = .grin }
            return pose
        }
        sit(&pose, set)
        if time < yawns {
            pose.eyes = time > sits + 0.35 ? .bored : .open
        } else if time < sleeps {
            let yawn = sin(set.progress(yawns, sleeps) * .pi)
            pose.rightHand = chin.mixed(with: CGPoint(x: 24, y: -72), by: min(1, yawn * 1.6))
            pose.gaze = CGPoint(x: 0, y: -0.3)
            pose.tilt = 0.12 - 0.3 * yawn
            pose.eyes = yawn > 0.3 ? .squeezed : .bored
            pose.mouth = yawn > 0.15 ? .yawn : .smile
        } else {
            sleep(&pose, set)
        }
        return pose
    }

    /// On the box, with swinging feet and its head in its hand.
    private static func sit(_ pose: inout Mouse.Pose, _ set: StageSet) {
        let since = set.time - sits
        pose.place = seat(set)
        pose.isSitting = true
        pose.dangle = since * 6 * (1 - 0.4 * set.ease(yawns, sleeps))
        pose.stretch = 1 - 0.22 * exp(-since * 9) * cos(since * 18)
        let rest = set.ease(sits + 0.05, sits + 0.3)
        pose.leftHand = tossed.left
            .mixed(with: CGPoint(x: -40, y: -8 - 7 * max(0, sin(since * 14)) * (1 - set.ease(yawns, sleeps))), by: rest)
        pose.rightHand = tossed.right.mixed(with: chin, by: rest)
        // Its head follows the spark until it can't be bothered any more.
        pose.tilt = 0.12 * rest + 0.2 * pose.gaze.x * rest * (1 - set.ease(yawns - 0.25, yawns))
    }

    private static func sleep(_ pose: inout Mouse.Pose, _ set: StageSet) {
        let nod = set.ease(sleeps, sleeps + 0.6)
        let breath = sin((set.time - sleeps) * 3)
        // It sinks to the side and catches itself.
        pose.angle = 0.13 * nod
        pose.tilt = 0.12 + 0.24 * nod + 0.05 * breath
        pose.stretch = 1 - 0.06 * nod + 0.035 * breath
        pose.dangle = 0.4 * breath
        pose.leftHand = CGPoint(x: -40, y: -8)
        pose.rightHand = chin.mixed(with: CGPoint(x: 38, y: -12), by: nod)
        pose.eyes = .asleep
        pose.mouth = breath > 0.3 && nod == 1 ? .gasp : .smile
        pose.gaze = CGPoint(x: 0.3 * nod, y: 0.3)
    }

    /// Silence. One eye opens and looks for the fuse, then both look at the box, and then at you.
    private static func wakingPose(_ set: StageSet) -> Mouse.Pose {
        let time = set.time
        var pose = standing(set)
        sit(&pose, set)
        sleep(&pose, set)
        guard time > wakes else { return pose }
        let up = set.ease(looksDown - 0.05, looksDown + 0.08)
        pose.angle *= 1 - up
        pose.tilt *= 1 - up
        pose.stretch += (1.06 - pose.stretch) * up
        pose.mouth = .smile
        pose.eyes = .peeking
        pose.gaze = CGPoint(x: 1, y: 0.9)
        // It leans over to the hole. Is it out?
        pose.angle += 0.2 * set.ease(wakes + 0.12, wakes + 0.25) * (1 - up)
        guard time > looksDown else { return pose }
        pose.eyes = .wide
        pose.gaze = CGPoint(x: 0, y: time < looksUp ? 1 : 0)
        // It holds quite still. Then the box takes a breath.
        pose.mouth = time < swells ? .worry : .gasp
        let scare = set.ease(swells, swells + 0.12)
        pose.leftHand = pose.leftHand.mixed(with: CGPoint(x: -38, y: -84), by: scare)
        pose.rightHand = pose.rightHand.mixed(with: CGPoint(x: 38, y: -84), by: scare)
        pose.place.y -= rise(set)
        pose.stretch *= 1 + 0.08 * bulge(set)
        return pose
    }

    /// Where the feet of a mouse are, `distance` below a point, when it is turned by `angle` around that point.
    private static func feet(_ distance: CGFloat, below center: CGPoint, angle: Double) -> CGPoint {
        CGPoint(x: center.x - sin(angle) * distance, y: center.y + cos(angle) * distance)
    }
    /// The place of a hand on the screen, for a mouse that stands upright.
    private static func spot(of hand: CGPoint, _ pose: Mouse.Pose) -> CGPoint {
        CGPoint(x: pose.place.x + hand.x * mouseScale, y: pose.place.y + hand.y * mouseScale)
    }
    private static let middleHeight: CGFloat = 80 * mouseScale

    /// Up with the lid, down into the wheel, and then it has to run.
    private static func flyingPose(_ set: StageSet) -> Mouse.Pose {
        let time = set.time
        var pose = Mouse.Pose()
        pose.goggles = 1
        pose.tail = time * 9
        let wheel = wheel(at: max(time, boards), set)
        pose.place = feet(FuseCrate.wheelFloor, below: wheel.center, angle: wheel.tilt)
        guard time > boards else {
            let way = set.progress(bursts, boards)
            pose.place = seat(set).mixed(with: pose.place, by: way)
            // Up like a cork, a moment in the air, and down head over heels.
            pose.place.y -= min(640, set.size.height * 0.58) * pow(sin(way * .pi), 0.8)
            pose.angle = 2 * .pi * StageSet.ease(0.3, 0.95, at: way)
            pose.stretch = 1 + 0.3 * (1 - StageSet.ease(0.05, 0.35, at: way))
            pose.legs = 11
            pose.leftHand = CGPoint(x: -50, y: -88 + 12 * sin(time * 31))
            pose.rightHand = CGPoint(x: 50, y: -88 - 12 * sin(time * 31))
            pose.stride = time * 26
            pose.eyes = .wide
            pose.mouth = .gasp
            return pose
        }
        // It lands on all fours, and then it has to run, faster and faster.
        let lands = set.ease(boards, boards + 0.22)
        let steps = (time - boards) * 13 + pow(time - boards, 2) * 2.5
        pose.stride = steps
        pose.pace = 8 + 17 * lands
        pose.legs = 9 * lands
        pose.stretch = 0.72 + 0.28 * lands
        pose.angle = wheel.tilt + 0.16
        let arms = (
            left: CGPoint(x: -14 + 30 * sin(steps + .pi), y: -46), right: CGPoint(x: 16 + 30 * sin(steps), y: -46)
        )
        pose.leftHand = CGPoint(x: -50, y: -70).mixed(with: arms.left, by: lands)
        pose.rightHand = CGPoint(x: 50, y: -70).mixed(with: arms.right, by: lands)
        pose.gaze = CGPoint(x: 0.9, y: 0)
        // First it runs for its life, then it finds out that this is fun, and then the post creaks.
        let isFun = (boards + 0.4..<creaks).contains(time)
        if isFun {
            // Look, no hands!
            let up = set.ease(boards + 0.4, boards + 0.55) * (1 - set.ease(creaks - 0.05, creaks))
            pose.leftHand = pose.leftHand.mixed(with: CGPoint(x: -50, y: -98 + 8 * sin(time * 17)), by: up)
            pose.rightHand = pose.rightHand.mixed(with: CGPoint(x: 50, y: -98 - 8 * sin(time * 17)), by: up)
        }
        pose.eyes = isFun ? .happy : .wide
        pose.mouth = isFun ? .grin : (creaks..<drops).contains(time) ? .worry : .gasp
        if (creaks..<drops).contains(time) { pose.gaze = CGPoint(x: 0.2, y: 1) }
        if time > rolls { ride(&pose, set) }
        return pose
    }

    /// Around the screen: it still keeps up, then it gets dizzy, and then it sees where this ends.
    private static func ride(_ pose: inout Mouse.Pose, _ set: StageSet) {
        let part = set.progress(rolls, crashes)
        pose.angle += 0.16 * sin((set.time - rolls) * 13)
        pose.tilt = 0.14 * sin((set.time - rolls) * 17)
        guard part > 0.24 else { return }
        // The legs are too slow by now, until it braces itself.
        let dizzy = StageSet.ease(0.24, 0.28, at: part)
        let braces = StageSet.ease(0.93, 0.96, at: part)
        pose.leftHand = pose.leftHand.mixed(with: CGPoint(x: -50, y: -66 + 24 * sin(set.time * 23)), by: dizzy)
            .mixed(with: CGPoint(x: 38, y: -70), by: braces)
        pose.rightHand = pose.rightHand.mixed(with: CGPoint(x: 50, y: -66 - 24 * sin(set.time * 23)), by: dizzy)
            .mixed(with: CGPoint(x: 52, y: -58), by: braces)
        pose.pace += 3 * dizzy - 21 * braces
        if part < 0.93 {
            pose.eyes = .dizzy
            pose.mouth = part < 0.55 ? .yawn : .worry
            pose.gaze = .zero
        }
        tumble(&pose, set)
        pose.angle -= 0.3 * set.ease(crashes - 0.18, crashes - 0.05)
    }

    /// Then the wheel takes it along, head over heels, twice.
    private static func tumble(_ pose: inout Mouse.Pose, _ set: StageSet) {
        let wheel = wheel(at: set.time, set)
        let turn = 2 * 2 * .pi * StageSet.smooth(StageSet.progress(0.34, 0.9, at: set.progress(rolls, crashes)))
        pose.place = feet(FuseCrate.wheelFloor, below: wheel.center, angle: wheel.tilt + turn)
        pose.angle += turn
    }

    /// Out of the wheel and head first into the box.
    private static func divingPose(_ set: StageSet) -> Mouse.Pose {
        let time = set.time
        var pose = Mouse.Pose()
        pose.goggles = 1
        // For a moment it sticks to the rim.
        let sticks = 0.1
        let way = set.progress(crashes + sticks, dives)
        let stop = set.ease(crashes, crashes + sticks)
        let hub = wheel(at: crashes, set).center
        let from = CGPoint(x: hub.x + 34 * stop, y: hub.y + 12)
        let above = CGPoint(x: boxX(set), y: boxTop(set) - 98 * mouseScale)
        var center = from.mixed(with: above, by: way)
        center.y -= 210 * sin(way * .pi)
        // It gets stuck, with its legs in the air.
        center.y += 88 * set.progress(dives, dives + 0.12) + 120 * pow(set.progress(slips, bang), 2)
        pose.angle = 0.35 * stop + (.pi - 0.35) * way
        pose.stretch = way > 0 ? 1 + 0.14 * sin(way * .pi) : 1 - 0.2 * stop
        pose.place = feet(middleHeight, below: center, angle: pose.angle)
        pose.leftHand = CGPoint(x: -50, y: -88)
        pose.rightHand = CGPoint(x: 50, y: -88)
        pose.stride = time * 27
        pose.pace = 17
        pose.legs = 10 * way
        pose.eyes = .wide
        pose.mouth = .gasp
        return pose
    }

    /// It comes up black, and very happy.
    private static func cheeringPose(_ set: StageSet) -> Mouse.Pose {
        let time = set.time
        var pose = Mouse.Pose()
        let up = set.ease(popsUp, popsUp + 0.22)
        let pushed = 160 * set.ease(bonks, bonks + 0.14)
        pose.soot = 1
        pose.place = CGPoint(x: boxX(set), y: set.ground + 190 - 238 * up - 14 * sin(up * .pi) + pushed)
        pose.goggles = 1 - set.ease(cleans, cleans + 0.2)
        let lift = set.ease(cleans - 0.15, cleans) * (1 - set.ease(cleans + 0.25, cleans + 0.45))
        let cheer = set.ease(cheers - 0.1, cheers + 0.1)
        pose.leftHand = CGPoint(x: -40, y: -62).mixed(with: CGPoint(x: -24, y: -104), by: lift)
        pose.rightHand = CGPoint(x: 40, y: -62).mixed(with: CGPoint(x: 52, y: -108 - 5 * sin(time * 12)), by: cheer)
        pose.tilt = 0.09 * sin((time - cheers) * 6) * cheer
        pose.eyes = time < blooms + 0.2 ? .wide : cheer > 0.5 ? .happy : .open
        pose.mouth = cheer > 0.2 ? .grin : .worry
        // Where did it go? Oh! And there is something else up there.
        if time > cleans { pose.gaze = CGPoint(x: 0, y: -1) }
        if time > cleans, time < blooms + 0.2 { pose.mouth = .gasp }
        if time > bonks - 0.45 {
            pose.eyes = .wide
            pose.mouth = .smile
        }
        return pose
    }

    /// Where the hand with the sparkler is. It stays outside when the lid falls on the mouse, and leaves with the box.
    private static func sparklerHand(at time: Double, _ set: StageSet) -> CGPoint {
        let pose = cheeringPose(set.at(min(time, bonks)))
        let out = CGPoint(
            x: currentBoxX(at: time, set) + 56, y: boxTop(set) - 62 - 6 * sin((time - bonks) * 16))
        return spot(of: pose.rightHand, pose).mixed(with: out, by: StageSet.ease(bonks, bonks + 0.14, at: time))
    }

    /// It has brought one more.
    static func sparkler(_ set: StageSet, _ context: GraphicsContext) {
        guard set.time > cheers else { return }
        func tip(_ time: Double) -> CGPoint {
            let hand = sparklerHand(at: time, set)
            return CGPoint(x: hand.x + 17, y: hand.y - 52)
        }
        let (hand, end) = (sparklerHand(at: set.time, set), tip(set.time))
        context.tube(.line([(hand.x, hand.y), (end.x, end.y)]), 2.6, Paint.shade, edge: 5.4)
        if set.time > bonks + 0.05 {
            Mouse.drawArm(
                from: CGPoint(x: currentBoxX(at: set.time, set) + 46, y: boxTop(set) + 20), to: hand,
                scale: mouseScale, in: context)
        }
        BurningFuse.draw(set, in: context, strength: set.ease(cheers, cheers + 0.3), scale: 1.25) {
            $0 > cheers ? tip($0) : nil
        }
    }

    /// The match in the hand of the mouse, which then falls to the ground.
    static func match(_ set: StageSet, _ context: GraphicsContext) {
        let pose = lightingPose(set.at(min(set.time, burns + 0.12)))
        let hand = spot(of: pose.leftHand, pose)
        let fall = max(0, set.time - burns - 0.12)
        var match = context
        match.opacity *= 1 - set.ease(burns + 0.2, burns + 0.35)
        match.translateBy(x: hand.x - 30 * fall, y: hand.y + 500 * fall * fall)
        match.rotate(by: .radians(-fall * 8))
        match.tube(.line([(8, 5), (-24, -6)]), 3.4, Paint.cookie, edge: 6.4)
        match.paint(.circle(-26, -7, 5), Paint.cranberry, outline: 1.4)
        let flare = set.ease(strikes, strikes + 0.15)
        guard flare > 0, fall == 0 else { return }
        match.glow(at: CGPoint(x: -28, y: -14), radius: 46, color: Paint.candleGlow, strength: 0.8 * flare)
        var flame = match
        flame.translateBy(x: -27, y: -8)
        MatchFlame.draw(size: flare, time: set.time, in: flame)
    }
}
