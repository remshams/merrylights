import MerryCore
import SwiftUI

/// How it ends: the new one tries on the hat that the old one lost, and is an old one itself before it knows.
extension OldYearShow {
    /// Pop, it has a moustache.
    private static let growsMoustache = 18.05
    /// The others are out. It folds its arms and stays.
    private static let refusesToGo = 20.0
    private static let peeks = 20.6
    private static let isTapped = 20.85
    private static let shakesHead = 21.2
    private static let isGrabbed = 21.65
    /// The first tug isn't enough.
    private static let isTugged = 21.75
    private static let isPulled = 22.2
    /// Even the hat needs a moment.
    private static let hatFalls = 22.65
    private static let hatIsCaught = 22.95
    private static let sinksDown = 23.6

    /// The hat is a little too big, but it looks good in it. And then: krk.
    static func tryingHat(_ pose: inout DigitFigure.Pose, _ row: Row) {
        let time = row.time
        if time < wearsHat {
            let hat = lostHatPlace(row)
            let reach = StageSet.ease(findsHat, findsHat + 0.3, at: time)
            pose.rightHand = CGPoint(x: 72, y: -90).mixed(
                with: CGPoint(x: hat.x - pose.place.x + 20, y: hat.y - 4), by: reach)
            pose.gaze = CGPoint(x: 0.9, y: time < findsHat + 0.4 ? 0.9 : -0.5)
            pose.mouth = .smile
        } else if time < cracks {
            // It bows to its fans.
            let age = time - wearsHat
            pose.headgear = .topHat
            pose.mouth = .laugh
            pose.eyes = .happy
            pose.stretch = 1 - 0.16 * exp(-age * 7) * cos(age * 20)
            pose.lean = 0.1 * sin(StageSet.progress(0.15, 0.85, at: age) * 2 * .pi)
            pose.leftHand = CGPoint(x: -84, y: -168)
            pose.rightHand = CGPoint(x: 84, y: -168)
        } else {
            ageing(&pose, row)
            if time > refusesToGo { refusing(&pose, row) }
        }
    }

    /// First the crack, then the moustache, and then the rest of it.
    private static func ageing(_ pose: inout DigitFigure.Pose, _ row: Row) {
        let age = row.time - cracks
        let sinks = StageSet.ease(sighs, sighs + 0.35, at: row.time)
        pose.headgear = .topHat
        pose.crack = StageSet.ease(0, 0.06, at: age) * (1 + 0.5 * exp(-age * 8))
        pose.place.y = -30 * sin(StageSet.progress(0, 0.26, at: age) * .pi)
        pose.lean = 0.2 * exp(-age * 5) * sin(age * 24)
        pose.eyes = age < 0.22 ? .squeezed : .wide
        pose.gaze = CGPoint(x: 0.7, y: 1)
        pose.mouth = .gasp
        pose.brows = -0.8
        let up = CGPoint(x: 74, y: -150)
        pose.leftHand = CGPoint(x: -70, y: up.y + 70 * sinks)
        pose.rightHand = CGPoint(x: up.x, y: up.y + 70 * sinks)
        pose.stretch = 1 - 0.12 * sinks
        let grown = row.time - growsMoustache
        if grown > 0 {
            // Out it comes like a spring, and it squints down at it.
            pose.moustache = 1 - exp(-grown * 7) * cos(grown * 22)
            pose.stretch += 0.08 * exp(-grown * 7) * cos(grown * 22)
            pose.gaze = CGPoint(x: 0, y: 1)
        }
        if row.time > sighs {
            // The color of the old one runs down over it.
            pose.ageing = StageSet.progress(sighs, sighs + 0.55, at: row.time)
            pose.gaze = CGPoint(x: 0, y: 1 - StageSet.ease(sighs + 0.5, sighs + 0.65, at: row.time))
            pose.eyes = .open
            pose.mouth = .flat
            pose.brows = -0.4
        }
    }

    /// It is old enough now to stay where it is, as it has learned from the best. But the others know how to end that.
    private static func refusing(_ pose: inout DigitFigure.Pose, _ row: Row) {
        let time = row.time
        let folds = StageSet.ease(refusesToGo, refusesToGo + 0.2, at: time)
        pose.leftArmIsInFront = true
        pose.leftHand = CGPoint(x: -70, y: -80).mixed(with: CGPoint(x: 34, y: -108), by: folds)
        pose.rightHand = CGPoint(x: 74, y: -80).mixed(with: CGPoint(x: -30, y: -94), by: folds)
        pose.stretch = 0.88 + 0.09 * folds
        pose.brows = 1
        let isAskedToCome = time > isTapped + 0.05
        pose.gaze = isAskedToCome ? CGPoint(x: -1, y: 0.8) : .zero
        if time > shakesHead {
            // No, no, no.
            pose.gaze = CGPoint(x: sin((time - shakesHead) * 14), y: 0)
            pose.lean = 0.06 * pose.gaze.x
        }
        if time > isGrabbed {
            pose.gaze = CGPoint(x: -0.5, y: 1)
            pose.eyes = .wide
            pose.brows = -1
            pose.mouth = .gasp
            pose.leftHand = CGPoint(x: -78, y: -196)
            pose.rightHand = CGPoint(x: 82, y: -196)
            pose.lean = 0.05 * sin((time - isGrabbed) * 26)
            pose.place.y = pulledDown(time)
            pose.stretch = 1 + 0.12 * StageSet.ease(isTugged, isTugged + 0.1, at: time)
        }
        if time > isPulled { pose.headgear = .bare }
    }

    /// Down a bit, up again with all its strength, and then down for good.
    private static func pulledDown(_ time: Double) -> CGFloat {
        let tug = StageSet.ease(isTugged, isTugged + 0.1, at: time) - StageSet.ease(isTugged + 0.15, isPulled, at: time)
        return 52 * tug + 340 * pow(StageSet.progress(isPulled, isPulled + 0.26, at: time), 1.5)
    }

    /// Its neighbor looks over the edge. It taps the last one, takes its leg, and that's that.
    static func puller(_ row: Row, _ stage: GraphicsContext) {
        let time = row.time
        guard time > peeks else { return }
        let last = row.new.count - 1
        var pose = DigitFigure.Pose()
        let rises = StageSet.ease(peeks, peeks + 0.25, at: time)
        pose.place = CGPoint(x: row.x(last - 1), y: 320 - 210 * rises + pulledDown(time))
        pose.gaze = CGPoint(x: 1, y: time > isGrabbed ? 0 : -0.6)
        pose.brows = time > shakesHead ? 1 : nil
        pose.mouth = time > isTugged ? .effort : .flat
        pose.headgear = .bare
        // The hand goes to its place on the last one, not on the neighbor.
        let taps = time < shakesHead ? 16 * abs(sin(max(0, time - isTapped) * 13)) : 0
        let shoulder = CGPoint(x: Row.pitch - 52 + taps, y: -92)
        let leg = CGPoint(x: Row.pitch - 22, y: -30 + pulledDown(time))
        let hand = shoulder.mixed(with: leg, by: StageSet.ease(isGrabbed - 0.15, isGrabbed, at: time))
        pose.rightHand = CGPoint(x: hand.x, y: hand.y - 110 - pulledDown(time))
        let isNew = last - 1 >= row.change
        // Then it has become old as well.
        if isNew { (pose.ageing, pose.moustache) = (1, 1) }
        DigitFigure(digit: row.new[last - 1], role: isNew ? .new : .resident).draw(pose, in: stage)
    }

    // MARK: Hats

    /// The top of the head of the last new digit.
    private static func crown(_ row: Row) -> CGPoint {
        let last = row.new.count - 1
        let crown = DigitFigure(digit: row.new[last], role: .new).crown
        return CGPoint(x: row.x(last) + crown.x, y: crown.y)
    }

    /// The brim of the hat that the old one lost: up in the air, down beside the new one, and onto its head.
    private static func lostHatPlace(_ row: Row) -> CGPoint {
        let time = row.time
        let old = DigitFigure(digit: row.old[row.change], role: .old).crown
        let home = CGPoint(x: row.guestX + old.x, y: old.y)
        let floor = CGPoint(x: row.guestX - 14, y: -6)
        // Up for a while and then down, faster and faster.
        let falls = StageSet.progress(popsHat, popsHat + 1, at: time)
        let place = CGPoint(
            x: home.x + (floor.x - home.x) * falls,
            y: min(floor.y, home.y + (floor.y - home.y) * falls - 640 * falls * (1 - falls)))
        let lift = StageSet.ease(findsHat + 0.35, wearsHat, at: time)
        var way = place.mixed(with: crown(row), by: lift)
        way.y -= 60 * sin(lift * .pi)
        return way
    }

    /// The brim of the hat that the new one leaves in the air: down into a hand, up for a goodbye, and gone.
    private static func caughtHatPlace(_ row: Row) -> CGPoint {
        let time = row.time
        let head = crown(row)
        let hangs = min(time, hatFalls) - isPulled
        let falls = pow(StageSet.progress(hatFalls, hatIsCaught, at: time), 2)
        let sinks = pow(StageSet.progress(sinksDown, sinksDown + 0.3, at: time), 2)
        return CGPoint(
            x: head.x,
            y: head.y - 14 * sin(hangs * 5) * (1 - falls) + 130 * falls - 34 * greeting(time) + 260 * sinks)
    }

    /// How far the hat is raised for a goodbye, from 0 to 1.
    private static func greeting(_ time: Double) -> Double {
        StageSet.ease(hatIsCaught + 0.1, hatIsCaught + 0.25, at: time)
            - StageSet.ease(hatIsCaught + 0.42, sinksDown, at: time)
    }

    /// An arm from below catches the hat at its brim, and raises it once more.
    static func lastGreeting(_ row: Row, _ stage: GraphicsContext) {
        guard row.time > hatFalls else { return }
        var pose = DigitFigure.Pose()
        pose.place = CGPoint(x: row.x(row.new.count - 1), y: 320)
        pose.headgear = .bare
        pose.ageing = 1
        let brim = caughtHatPlace(row)
        let comes = StageSet.ease(hatFalls + 0.05, hatIsCaught, at: row.time)
        let lifted = 18 * greeting(row.time)
        pose.rightHand = CGPoint(
            x: brim.x + 32 - pose.place.x, y: 40 + (brim.y + 6 - lifted - 40) * comes - pose.place.y)
        DigitFigure(digit: row.new[row.new.count - 1], role: .new).draw(pose, in: stage)
    }

    /// The top hat while nobody wears it.
    static func looseHat(_ row: Row, _ stage: GraphicsContext) {
        let time = row.time
        guard (popsHat..<wearsHat).contains(time) || time > isPulled else { return }
        let isCaught = time > isPulled
        let place = isCaught ? caughtHatPlace(row) : lostHatPlace(row)
        var hat = stage
        hat.translateBy(x: place.x, y: place.y)
        hat.rotate(
            by: .radians(
                isCaught
                    ? 0.14 - 0.6 * greeting(time) : 2 * .pi * StageSet.progress(popsHat, popsHat + 1, at: time) - 0.1))
        DigitFigure.topHat(in: hat)
    }

    /// There is no room for a propeller under a top hat, so the cap takes off, to the side where nobody stands.
    static func looseCap(_ row: Row, _ stage: GraphicsContext) {
        let age = row.time - wearsHat
        guard age > 0, age < 1 else { return }
        var cap = stage
        let head = crown(row)
        cap.translateBy(x: head.x + 32 + 260 * age, y: head.y - 420 * age + 860 * age * age)
        cap.rotate(by: .radians(age * 5))
        DigitFigure.cap(propeller: row.time * 26, in: cap)
    }
}
