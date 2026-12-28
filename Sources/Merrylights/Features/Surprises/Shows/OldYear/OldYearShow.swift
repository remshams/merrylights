import MerryCore
import SwiftUI

/// The year stands on the ground in digits. The new year's last digit comes with a suitcase, but the old one holds on to
/// its neighbor. Pushing helps only for a moment. When it is gone at last, it sneaks back as one digit too many, and
/// then the suitcase turns out to be for its retirement.
///
/// When more than one digit changes, such as from 2029 to 2030, all of them are pushed out and replaced together.
enum OldYearShow: SurpriseShow {
    static let stills = [
        (name: "old-year", time: 4.95), (name: "old-year-holds-on", time: 7.6),
        (name: "old-year-comes-back", time: 13.0), (name: "old-year-retires", time: 14.9),
        (name: "old-year-ages", time: 19.4),
    ]

    /// Any two digits will do, because an emblem doesn't know the date.
    static func emblem(_ box: GraphicsContext) {
        var stage = box
        stage.translateBy(x: 32, y: 60)
        stage.scaleBy(x: 0.215, y: 0.215)
        var old = DigitFigure.Pose()
        old.place = CGPoint(x: 72, y: 0)
        old.lean = 0.18
        old.brows = 1
        old.gaze.x = -1
        old.mouth = .flat
        DigitFigure(digit: 6, role: .old).draw(old, in: stage)
        var new = DigitFigure.Pose()
        new.place = CGPoint(x: -72, y: 0)
        new.lean = 0.2
        new.gaze.x = 1
        new.brows = 1
        new.mouth = .effort
        new.leftHand = CGPoint(x: 84, y: -120)
        new.rightHand = CGPoint(x: 90, y: -84)
        DigitFigure(digit: 7, role: .new).draw(new, in: stage)
    }

    // MARK: Moments

    /// The digits hop in one after the other.
    private static let hopPause = 0.13
    private static let hop = 0.6
    private static let enters = 1.1
    private static let arrives = 2.7
    private static let taps = 2.8
    private static let refuses = 3.1
    private static let grabs = 3.5
    private static let pushes = 3.8
    /// It takes a deep breath, and its belly throws the new one back.
    private static let swells = 4.4
    private static let snapsBack = 4.85
    private static let lands = 5.35
    private static let backsOff = 5.65
    private static let charges = 6.1
    private static let hits = 6.5
    /// The neighbor has had enough of the hand. One good slap frees it.
    private static let notices = 6.95
    private static let letsGo = 7.85
    /// It hangs in the air until it understands.
    private static let flies = 8.4
    private static let isOutOfSight = flies + 1.2
    private static let cheers = 8.95
    private static let sneaksBack = 10.2
    private static let stands = 11.25
    private static let isCaught = 11.75
    private static let reaches = 12.2
    private static let gives = 12.8
    /// The top hat flies off, and the clothes come out of the suitcase in a cloud.
    static let popsHat = 13.2
    private static let retires = 13.55
    private static let leaves = 14.45
    private static let isGone = 16.05
    /// The new one finds the hat, and gets its first crack.
    static let findsHat = 15.65
    static let wearsHat = 16.45
    static let cracks = 17.4
    /// It looks at the crack, and then at whoever is watching.
    static let sighs = 18.65
    private static let hopsOut = 19.45

    // MARK: Stage

    /// So far down, nobody sees a digit.
    static let below: CGFloat = 320

    /// How far the belly throws the new ones back, and how far they go back from there for the run-up, in places.
    static let (thrownBack, backingOff): (CGFloat, CGFloat) = (0.4, 0.45)

    /// Who stands where. All lengths are in the units of the figures.
    struct Row {
        static let pitch: CGFloat = 146

        let set: StageSet
        let time: Double
        let old: [Int]
        let new: [Int]
        /// The first place where the digit changes.
        let change: Int
        /// The size of a figure's point on the screen.
        let scale: CGFloat

        init(_ set: StageSet) {
            self.set = set
            time = set.time
            new = DigitLine.digits(of: set.newYear)
            old = DigitLine.digits(of: set.newYear - 1)
            change = zip(old, new).prefix { $0 == $1 }.count
            // On the left the others move aside for the new digits. On the right the old ones are pushed away, not as far,
            // but the last one stretches out an arm.
            var places = CGFloat(new.count) / 2 + CGFloat(new.count - change) + 0.75
            // Nobody stands on the left who would stay in the picture when the new ones are thrown back.
            if change == 0 { places += thrownBack + backingOff }
            scale = set.scale(toFit: 2 * places * Self.pitch, atMost: min(1.4 * set.size.height / 900, 2))
        }

        var width: CGFloat { self.set.size.width / scale }
        /// How many places the new digits are away from theirs when they stand beside the old ones.
        var distance: CGFloat { CGFloat(new.count - change) * Self.pitch }

        /// Where the old one stands when it is back, as one digit too many.
        var guestX: CGFloat { x(new.count) + 6 }

        func x(_ index: Int) -> CGFloat {
            width / 2 + (CGFloat(index) - CGFloat(new.count) / 2) * Self.pitch
        }
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let row = Row(set)
        var stage = context
        stage.translateBy(x: 0, y: set.ground - 5)
        stage.scaleBy(x: row.scale, y: row.scale)
        let oldPose = oldPose(row)
        for index in 0..<row.change { resident(index, row, stage) }
        for index in row.old.indices where index > row.change { companion(index, row, oldPose, stage) }
        // The hat falls down behind it, and is there when it has left.
        if row.time < findsHat { looseHat(row, stage) }
        if row.time < isOutOfSight || row.time > sneaksBack {
            let role: DigitFigure.Role = row.time > retires ? .retired : .old
            DigitFigure(digit: row.old[row.change], role: role).draw(oldPose, in: stage)
        }
        newcomers(row, stage)
        // The slapping hand comes down on top of the other one.
        if row.change > 0, slaps(row.time) { resident(row.change - 1, row, stage) }
        suitcase(row, oldPose, stage)
        if row.time > findsHat { looseHat(row, stage) }
        looseCap(row, stage)
        puller(row, stage)
        lastGreeting(row, stage)
        effects(row, oldPose, stage)
    }

    /// Up from below the screen, with a little squash.
    private static func hopIn(_ pose: inout DigitFigure.Pose, _ index: Int, _ row: Row) {
        let start = hopPause * Double(index)
        if row.time < start + hop {
            let way = StageSet.progress(start, start + hop, at: row.time)
            pose.place.y = below * (1 - way) - 150 * sin(way * .pi)
            pose.stretch = 1.08
        } else if row.time < start + hop + 0.4 {
            let age = row.time - start - hop
            pose.stretch = 1 - 0.13 * exp(-age * 7) * cos(age * 22)
        }
    }

    /// Down again at the end. The last one doesn't want to go.
    private static func hopOut(_ pose: inout DigitFigure.Pose, _ index: Int, _ row: Row) {
        let age = row.time - hopsOut - hopPause * Double(index)
        if age > 0 { pose.place.y = -420 * age + 1500 * age * age }
    }

    /// The whole row hops when the year is complete.
    private static func joy(_ index: Int, _ row: Row) -> CGFloat {
        let time = row.time - cheers - 0.12 * Double(index)
        guard time > 0 else { return 0 }
        return 46 * abs(sin(time * 7)) * (1 - StageSet.ease(sneaksBack - 0.5, sneaksBack - 0.1, at: row.time))
    }

    /// Both hands up. `phase` moves the wave of the hands, so that not everybody waves at once.
    private static func cheering(_ pose: inout DigitFigure.Pose, _ index: Int, _ row: Row, phase: Double) {
        let wave = 12 * sin(row.time * 14 + phase)
        pose.eyes = .happy
        pose.mouth = .laugh
        pose.place.y -= joy(index, row)
        pose.leftHand = CGPoint(x: -72, y: -200 + wave)
        pose.rightHand = CGPoint(x: 76, y: -200 - wave)
    }

    // MARK: The digits that stay

    private static func residentPose(_ index: Int, _ row: Row) -> DigitFigure.Pose {
        let time = row.time
        var pose = DigitFigure.Pose()
        // They make room for the new one, and the arm of the old one pulls them back.
        let room = StageSet.ease(arrives - 0.9, arrives, at: time) - StageSet.ease(hits, hits + 0.3, at: time)
        pose.place = CGPoint(x: row.x(index) - row.distance * room, y: 0)
        if time > arrives - 0.9, time < arrives { pose.stride = time * 14 }
        hopIn(&pose, index, row)
        hopOut(&pose, index, row)
        switch time {
        case ..<enters: break
        case ..<arrives:
            // Everybody looks after the newcomer as it walks past.
            pose.gaze.x = min(1, max(-1, (newX(row) - pose.place.x) / 160))
        case ..<pushes: pose.gaze.x = 1
        case ..<(letsGo + 0.4): fighting(&pose, index, row)
        case ..<(cheers + 1.4):
            pose.gaze.x = 1
            if time > cheers { cheering(&pose, index, row, phase: Double(index)) }
        case ..<leaves:
            // One after the other notices that there is a digit too many.
            let looks = StageSet.ease(stands - 0.1 * Double(index), stands + 0.4, at: time)
            pose.gaze.x = looks
            pose.mouth = .flat
            if looks > 0.9 { pose.brows = time < reaches ? 0.8 : nil }
            if time > retires { pose.mouth = .smile }
        default:
            pose.gaze.x = 1
            if time < isGone {
                pose.eyes = .happy
                pose.rightHand = goodbye(time, index)
            } else if time > cracks {
                // They look, and then they look at whoever is watching. They know how this goes on.
                let looksBack = StageSet.ease(sighs - 0.2, sighs + 0.1, at: time)
                pose.eyes = time < sighs - 0.2 ? .wide : .open
                pose.gaze.x = 1 - looksBack
                pose.mouth = time < sighs - 0.2 ? .gasp : .smile
                pose.brows = time < sighs ? nil : -0.5
            }
        }
        return pose
    }

    private static func fighting(_ pose: inout DigitFigure.Pose, _ index: Int, _ row: Row) {
        let time = row.time
        pose.gaze.x = 1
        guard index == row.change - 1 else { return watching(&pose, index, row) }
        pose.mouth = time > hits ? .gasp : .flat
        // The old one pulls at it.
        pose.lean =
            0.07
            * (StageSet.ease(pushes, pushes + 0.4, at: time) - StageSet.ease(snapsBack, snapsBack + 0.15, at: time))
            + 0.12 * StageSet.ease(hits, hits + 0.3, at: time)
            - 0.12 * StageSet.ease(letsGo, letsGo + 0.2, at: time)
        pose.eyes = time > hits && time < notices ? .wide : .open
        if time > notices { slapping(&pose, index, row) }
    }

    /// The first one cheers the new one on. The others can hardly look.
    private static func watching(_ pose: inout DigitFigure.Pose, _ index: Int, _ row: Row) {
        if index == 0 {
            pose.leftHand = CGPoint(x: -74, y: -170 - 22 * abs(sin(row.time * 8)))
            pose.brows = 0.8
            pose.mouth = .laugh
        } else {
            pose.leftHand = CGPoint(x: -72, y: -186)
            pose.rightHand = CGPoint(x: 74, y: -186)
            pose.eyes = .wide
            pose.brows = -0.8
            pose.mouth = .gasp
        }
    }

    private static func goodbye(_ time: Double, _ index: Int) -> CGPoint {
        CGPoint(x: 78 + 14 * sin(time * 9 + Double(index)), y: -196)
    }

    private static func resident(_ index: Int, _ row: Row, _ stage: GraphicsContext) {
        DigitFigure(digit: row.new[index], role: .resident).draw(residentPose(index, row), in: stage)
    }

    /// Whether the neighbor hits the old one's fingers.
    private static func slaps(_ time: Double) -> Bool { time > notices && time < letsGo + 0.4 }

    private static func slapping(_ pose: inout DigitFigure.Pose, _ index: Int, _ row: Row) {
        let time = row.time
        pose.gaze = CGPoint(x: 0.9, y: 0.9)
        pose.brows = 1
        pose.mouth = .flat
        pose.leftArmIsInFront = true
        let handle = DigitFigure(digit: row.new[index], role: .resident).handle(pose)
        // Slowly up, a moment of joy, and quickly down. Then it stays there.
        let raised = min(
            StageSet.ease(notices + 0.1, notices + 0.55, at: time),
            1 - pow(StageSet.progress(letsGo - 0.12, letsGo, at: time), 1.6))
        pose.leftHand = CGPoint(x: handle.x + 4 - 122 * raised, y: handle.y - 14 - 104 * raised)
        pose.lean -= 0.08 * raised
    }

    // MARK: The old one

    /// How far the old digits are pushed away from their places.
    private static func pushed(_ row: Row) -> CGFloat {
        let time = row.time
        let end = row.distance + 0.42 * Row.pitch
        if time > hits {
            let slide = 1 - exp(-(time - hits) * 9)
            return end * slide + 5 * sin(time * 30) * slide
        }
        if time > snapsBack {
            let age = time - snapsBack
            return 0.55 * Row.pitch * exp(-age * 9) * cos(age * 20)
        }
        let way = StageSet.progress(pushes, swells, at: time)
        let trembles = time > pushes && time < swells ? 3 * sin(time * 32) : 0
        return 0.55 * Row.pitch * pow(way, 0.8) + trembles
    }

    private static func oldPose(_ row: Row) -> DigitFigure.Pose {
        let time = row.time
        var pose = DigitFigure.Pose()
        let home = row.x(row.change)
        pose.place = CGPoint(x: home + pushed(row), y: 0)
        pose.mouth = .flat
        hopIn(&pose, row.change, row)
        if time > flies { return time < sneaksBack ? flight(pose, row) : returning(row) }
        pose.gaze.x = time > arrives - 0.8 ? -1 : 0
        if time > refuses {
            pose.brows = 1
            // No, no, no.
            pose.gaze.x = time < grabs ? sin((time - refuses) * 16) : -1
            pose.lean = time < grabs ? 0.05 * sin((time - refuses) * 16) : 0
        }
        if time > grabs { pose.leftHand = grip(row, pose) }
        if time > letsGo {
            // Oh.
            let hand = StageSet.ease(letsGo, letsGo + 0.15, at: time)
            pose.leftHand = grip(row, pose).mixed(with: hangingHands.left, by: hand)
            pose.rightHand = flailing(time).mixed(with: hangingHands.right, by: hand)
            pose.lean = hangingLean - 0.1 * (1 - hand)
            pose.gaze = CGPoint(x: -0.9, y: 0.3)
            pose.eyes = .wide
            pose.brows = -1
            pose.mouth = .gasp
        } else if time > swells, time < snapsBack + 0.3 {
            let breath = StageSet.ease(swells, snapsBack - 0.06, at: time)
            pose.girth = 1 + 0.34 * breath * (1 - StageSet.ease(snapsBack, snapsBack + 0.12, at: time))
            pose.lean = 0.2 * (1 - breath) - 0.16 * StageSet.ease(snapsBack - 0.06, snapsBack, at: time)
            pose.eyes = time < snapsBack ? .wide : .happy
            pose.brows = 0
            pose.mouth = time < snapsBack ? .whistle : .flat
        } else if time > pushes, time < swells {
            pose.lean = 0.2 * StageSet.ease(pushes, pushes + 0.6, at: time)
            pose.eyes = .squeezed
            pose.mouth = .effort
        } else if time > snapsBack, time < hits {
            // It worked, so it is pleased with itself.
            pose.eyes = time < charges ? .happy : .wide
            pose.brows = 0
        } else if time > hits {
            pose.lean = 0.42 * StageSet.ease(hits, hits + 0.25, at: time)
            pose.eyes = time < hits + 0.4 || time > notices + 0.3 ? .wide : .squeezed
            pose.brows = -0.6
            // It sees the hand above its own.
            pose.mouth = time > notices + 0.3 ? .gasp : .effort
            pose.stride = time * 26
            pose.rightHand = CGPoint(x: 72, y: -90).mixed(
                with: flailing(time), by: StageSet.ease(hits, hits + 0.2, at: time))
        }
        return pose
    }

    /// Its free hand while it is pushed away.
    private static func flailing(_ time: Double) -> CGPoint {
        CGPoint(x: 150 + 10 * sin(time * 20), y: -178 + 8 * cos(time * 17))
    }

    /// Its left hand holds on to the neighbor, measured from its own place. Without a neighbor it holds on to the ground.
    private static func grip(_ row: Row, _ pose: DigitFigure.Pose) -> CGPoint {
        let spot = neighborHandle(row) ?? CGPoint(x: row.x(row.change) - 100, y: -12)
        let way = StageSet.ease(grabs, grabs + 0.25, at: row.time)
        return CGPoint(x: -60, y: -90).mixed(with: CGPoint(x: spot.x - pose.place.x, y: spot.y), by: way)
    }

    /// Where the old one holds on to its neighbor, if it has one.
    private static func neighborHandle(_ row: Row) -> CGPoint? {
        guard row.change > 0 else { return nil }
        let pose = residentPose(row.change - 1, row)
        let handle = DigitFigure(digit: row.new[row.change - 1], role: .resident).handle(pose)
        return CGPoint(x: pose.place.x + handle.x, y: handle.y)
    }

    /// How far it leans over when it hangs in the air.
    private static let hangingLean = 0.52
    private static let hangingHands = (left: CGPoint(x: -50, y: -196), right: CGPoint(x: 176, y: -168))

    /// Like a stone from a slingshot.
    private static func flight(_ start: DigitFigure.Pose, _ row: Row) -> DigitFigure.Pose {
        let age = row.time - flies
        var pose = start
        pose.place.x += 300 * age + (row.width - start.place.x) * 2.4 * age * age
        pose.place.y = -520 * age + 620 * age * age
        pose.spin = 9 * age
        pose.lean = hangingLean * (1 - StageSet.ease(0, 0.4, at: age))
        pose.eyes = .wide
        pose.brows = -1
        pose.mouth = .gasp
        let way = StageSet.ease(0, 0.4, at: age)
        // The arm that held on stays behind for a moment.
        pose.leftHand = hangingHands.left.mixed(with: CGPoint(x: -90 - 190 * sin(way * .pi), y: -170), by: way)
        pose.rightHand = hangingHands.right.mixed(with: CGPoint(x: 95, y: -190), by: way)
        return pose
    }

    /// Where the old one holds the suitcase.
    private static let guestHand = CGPoint(x: -62, y: -78)

    /// On tiptoe back into the row, caught, comforted and off to the beach.
    private static func returning(_ row: Row) -> DigitFigure.Pose {
        let time = row.time
        var pose = DigitFigure.Pose()
        let outside = row.width + 90
        let way = StageSet.progress(sneaksBack, stands, at: time)
        pose.place.x = outside + (row.guestX - outside) * way
        pose.mouth = .whistle
        if way < 1 {
            let step = way * 7 * .pi
            pose.stride = step
            pose.place.y = -9 * abs(sin(step))
            pose.gaze.x = -0.9
            pose.leftHand = CGPoint(x: -52, y: -92)
            pose.rightHand = CGPoint(x: -26, y: -88)
            pose.lean = -0.08
            return pose
        }
        if time < isCaught {
            // Who, me? I have always stood here.
            pose.gaze = CGPoint(x: 0.7, y: -0.9)
            pose.lean = 0.03 * sin(time * 6)
        } else if time < gives {
            let sinks = StageSet.ease(isCaught, isCaught + 0.4, at: time)
            pose.gaze = CGPoint(x: -0.8, y: 0.5 * sinks)
            pose.brows = -sinks
            pose.mouth = .flat
            pose.stretch = 1 - 0.07 * sinks
        } else if time < retires {
            pose.eyes = .wide
            pose.gaze = CGPoint(x: -0.7, y: 1)
            pose.mouth = .gasp
            if time > popsHat {
                pose.headgear = .bare
                pose.brows = -1
            }
        } else {
            let age = time - retires
            pose.stretch = 1 + 0.1 * exp(-age * 6) * cos(age * 20)
            pose.place.y = -34 * sin(StageSet.progress(0, 0.4, at: age) * .pi)
            pose.mouth = .laugh
            if time > leaves {
                let walk = time - leaves
                pose.place.x += (outside - row.guestX + 60) * walk / (isGone - leaves)
                pose.stride = walk * 11
                pose.place.y = -14 * abs(sin(walk * 11))
                pose.lean = 0.06 * sin(walk * 11)
                pose.rightHand = goodbye(time, 0)
            }
        }
        if time > gives { pose.leftHand = guestHand }
        return pose
    }

    /// The other old digits, when more than one changes. They know that their time has come.
    private static func companion(
        _ index: Int, _ row: Row, _ leader: DigitFigure.Pose, _ stage: GraphicsContext
    ) {
        guard row.time < isOutOfSight else { return }
        var pose = DigitFigure.Pose()
        pose.place = CGPoint(x: leader.place.x + CGFloat(index - row.change) * Row.pitch, y: 0)
        hopIn(&pose, index, row)
        pose.gaze.x = row.time > arrives - 0.8 ? -1 : 0
        pose.mouth = .flat
        if row.time > pushes {
            pose.lean = leader.lean * 0.6
            pose.eyes = .wide
            pose.stride = row.time * 20
        }
        if row.time > flies {
            pose.place.y = leader.place.y
            pose.spin = leader.spin * 0.8
            pose.mouth = .gasp
        }
        DigitFigure(digit: row.old[index], role: .old).draw(pose, in: stage)
    }

    // MARK: The new ones

    /// Where the new year's last digit is.
    private static func newX(_ row: Row) -> CGFloat {
        let time = row.time
        let goal = row.x(row.new.count - 1)
        let beside = goal - row.distance
        switch time {
        case ..<arrives:
            let outside: CGFloat = -80
            return outside + (beside - outside) * StageSet.progress(enters, arrives, at: time)
        case ..<snapsBack: return beside + max(0, pushed(row))
        case ..<hits:
            let thrown = StageSet.progress(snapsBack, lands, at: time)
            let back = beside + 0.55 * Row.pitch * (1 - thrown) - thrownBack * Row.pitch * thrown
            let away = -backingOff * Row.pitch * StageSet.ease(backsOff, charges - 0.05, at: time)
            let run = pow(StageSet.progress(charges, hits, at: time), 1.6)
            return (back + away) + (beside - back - away) * run
        default: return beside + (goal - beside) * (1 - exp(-(time - hits) * 9))
        }
    }

    private static func newcomers(_ row: Row, _ stage: GraphicsContext) {
        guard row.time > enters else { return }
        let last = row.new.count - 1
        let pose = newPose(row)
        for index in row.change..<last {
            // They push from behind, and do what the first one does.
            var follower = pose
            follower.place.x -= CGFloat(last - index) * Row.pitch
            follower.leftHand = nil
            // There is only one top hat.
            follower.headgear = .own
            hopOut(&follower, index, row)
            if row.time > cheers, row.time < sneaksBack {
                follower.leftHand = pose.leftHand
            } else if row.time > arrives, row.time < letsGo {
                follower.rightHand = CGPoint(x: Row.pitch - 40, y: -100)
            }
            DigitFigure(digit: row.new[index], role: .new).draw(follower, in: stage)
        }
        DigitFigure(digit: row.new[last], role: .new).draw(pose, in: stage)
    }

    private static func newPose(_ row: Row) -> DigitFigure.Pose {
        let time = row.time
        var pose = DigitFigure.Pose()
        pose.place = CGPoint(x: newX(row), y: 0)
        pose.gaze.x = 0.9
        pose.propeller = time * 9
        switch time {
        case ..<arrives:
            pose.stride = (time - enters) * 10
            pose.place.y = -10 * abs(sin((time - enters) * 10))
            pose.lean = 0.05 * sin((time - enters) * 10)
            pose.leftHand = CGPoint(x: -54, y: -84)
            pose.rightHand = CGPoint(x: 66 + 12 * sin(time * 12), y: -190)
            pose.mouth = .laugh
        case ..<snapsBack: pushing(&pose, row)
        case ..<hits: chargePose(&pose, row)
        case ..<sneaksBack: winning(&pose, row)
        default: generous(&pose, row)
        }
        return pose
    }

    /// Two hands on the old one.
    private static func hands(_ pose: inout DigitFigure.Pose, reach: CGFloat) {
        pose.leftHand = CGPoint(x: reach, y: -122)
        pose.rightHand = CGPoint(x: reach + 5, y: -86)
    }

    private static func pushing(_ pose: inout DigitFigure.Pose, _ row: Row) {
        let time = row.time
        if time < refuses {
            // Tap, tap. Excuse me.
            let tap = time > taps ? 14 * abs(sin((time - taps) * 12)) : 0
            pose.rightHand = CGPoint(x: Row.pitch - 48 - tap, y: -116)
        } else if time < pushes {
            pose.mouth = .gasp
            pose.eyes = time < grabs ? .open : .wide
            pose.brows = time < grabs ? -0.6 : nil
        } else {
            hands(&pose, reach: Row.pitch - 44)
            pose.lean = 0.3 * StageSet.ease(pushes, pushes + 0.4, at: time)
            pose.eyes = .squeezed
            pose.mouth = .effort
            pose.stride = time * 24
            pose.propeller = time * 24
        }
    }

    private static func chargePose(_ pose: inout DigitFigure.Pose, _ row: Row) {
        let time = row.time
        if time < lands {
            // Back through the air.
            let way = StageSet.progress(snapsBack, lands, at: time)
            pose.place.y = -120 * sin(way * .pi)
            pose.spin = -2 * .pi * way
            pose.eyes = .wide
            pose.mouth = .gasp
            pose.leftHand = CGPoint(x: -80, y: -180)
            pose.rightHand = CGPoint(x: 80, y: -180)
        } else if time < backsOff {
            let age = time - lands
            pose.stretch = 1 - 0.18 * exp(-age * 6) * cos(age * 18)
            pose.gaze = CGPoint(x: cos(time * 14), y: sin(time * 14))
            pose.mouth = .flat
            pose.lean = 0.06 * sin(time * 9)
        } else if time < charges {
            pose.stride = (time - backsOff) * 14
            pose.brows = 1
            pose.mouth = .effort
            pose.lean = 0.16 * StageSet.ease(charges - 0.3, charges, at: time)
        } else {
            pose.stride = time * 34
            pose.lean = 0.42
            pose.brows = 1
            pose.mouth = .effort
            pose.propeller = time * 30
            let up = StageSet.ease(charges, charges + 0.2, at: time)
            hands(&pose, reach: 40 + 60 * up)
        }
    }

    private static func winning(_ pose: inout DigitFigure.Pose, _ row: Row) {
        let time = row.time
        if time < flies {
            // The old one hangs farther away than it was.
            let push = StageSet.ease(hits, hits + 0.25, at: time)
            hands(&pose, reach: 100 + (Row.pitch * 1.42 - 144) * push)
            pose.lean = 0.42 - 0.22 * push
            pose.brows = 1
            pose.mouth = .effort
            pose.stride = time * 14
        } else if time < cheers {
            // That's that.
            let clap = 16 * abs(sin((time - flies) * 13))
            pose.leftHand = CGPoint(x: 44 - clap, y: -118 - clap * 0.5)
            pose.rightHand = CGPoint(x: 58 + clap, y: -118 + clap * 0.5)
            pose.mouth = .laugh
        } else {
            pose.gaze = .zero
            cheering(&pose, row.new.count - 1, row, phase: 0)
            pose.propeller = time * 26
        }
    }

    /// It notices the guest, has an idea, and hands over the suitcase.
    private static func generous(_ pose: inout DigitFigure.Pose, _ row: Row) {
        let time = row.time
        pose.gaze.x = StageSet.ease(stands - 0.3, stands + 0.2, at: time)
        pose.mouth = .flat
        if time > stands + 0.2, time < reaches { pose.brows = time < isCaught ? 0.8 : -0.5 }
        if time > reaches { pose.mouth = .smile }
        if time > reaches, time < gives + 0.3 {
            let suitcase = suitcaseHandle(row)
            let hand = CGPoint(x: suitcase.x - pose.place.x, y: suitcase.y)
            let isBehind = time < reaches + 0.35
            pose.gaze = CGPoint(x: isBehind ? -1 : 0.9, y: isBehind ? 0.8 : 0)
            pose.leftHand = CGPoint(x: -60, y: -90).mixed(
                with: hand, by: StageSet.ease(reaches, reaches + 0.3, at: time))
        } else if time > leaves, time < findsHat {
            pose.eyes = .happy
            pose.rightHand = goodbye(time, 3)
        } else if time > findsHat {
            tryingHat(&pose, row)
        }
    }

    // MARK: Things

    /// The handle of the suitcase from the moment the new one puts it down until the old one has it.
    private static func suitcaseHandle(_ row: Row) -> CGPoint {
        let parked = CGPoint(x: row.x(row.new.count - 1) - row.distance - 70, y: -63)
        let given = CGPoint(x: row.guestX + guestHand.x, y: guestHand.y)
        let way = StageSet.ease(reaches + 0.4, gives, at: row.time)
        var place = parked.mixed(with: given, by: way)
        // Below the faces.
        place.y -= 34 * sin(way * .pi)
        return place
    }

    private static func suitcase(_ row: Row, _ old: DigitFigure.Pose, _ stage: GraphicsContext) {
        let time = row.time
        guard time > enters else { return }
        var place = suitcaseHandle(row)
        var angle = 0.0
        if time < arrives {
            let pose = newPose(row)
            place = CGPoint(x: pose.place.x - 54, y: pose.place.y - 80)
            angle = 0.12 * sin((time - enters) * 10)
        } else if time < arrives + 0.25 {
            let way = StageSet.ease(arrives, arrives + 0.25, at: time)
            place = CGPoint(x: newX(row) - 54, y: -80).mixed(with: place, by: way)
        } else if time > gives {
            place = CGPoint(x: old.place.x + guestHand.x, y: old.place.y + guestHand.y + 4)
            angle = time > leaves ? 0.1 * sin(time * 11) : 0
        }
        var suitcase = stage
        suitcase.translateBy(x: place.x, y: place.y)
        suitcase.rotate(by: .radians(angle))
        let lid = StageSet.ease(popsHat - 0.2, popsHat, at: time) - StageSet.ease(leaves - 0.25, leaves - 0.1, at: time)
        DigitFigure.suitcase(lid: lid, in: suitcase)
    }

    private static func effects(_ row: Row, _ old: DigitFigure.Pose, _ stage: GraphicsContext) {
        let time = row.time
        let beside = row.x(row.change) - Row.pitch / 2
        stage.impactStars(at: CGPoint(x: beside, y: -110), age: time - hits, count: 14, reach: 110)
        stage.impactStars(at: CGPoint(x: beside, y: -120), age: time - snapsBack, count: 10, reach: 80)
        stage.changingCloud(at: CGPoint(x: old.place.x, y: -138), age: time - retires)
        let last = row.x(row.new.count - 1)
        stage.chips(at: CGPoint(x: last - 14, y: -84), age: time - cracks, color: DigitFigure.red)
        if let slapped = neighborHandle(row) {
            stage.impactStars(at: slapped, age: time - letsGo, count: 9, reach: 60)
        }
        sweat(row, stage)
        let beyond = Row.pitch / 2 + 40
        stage.confetti(from: row.x(0) - beyond, to: last + beyond, age: time - cheers)
    }

    /// Drops fly off whoever pushes or holds on.
    private static func sweat(_ row: Row, _ stage: GraphicsContext) {
        guard (pushes + 0.3..<swells).contains(row.time) || (hits + 0.3..<letsGo).contains(row.time) else { return }
        let life = 0.6
        for (index, _, age) in row.set.emissions(rate: 9, life: life) {
            let x = index.isMultiple(of: 2) ? newX(row) + 20 : row.x(row.change) + pushed(row) + 20
            let side = scatter(index, 61) * 2 - 1
            let place = CGPoint(x: x + side * (26 + 120 * age), y: -236 - 90 * age + 260 * age * age)
            let size = 5.5 * (1 - age / life)
            stage.paint(.circle(place.x, place.y, size), Color(hex: 0xA9DCF7), outline: 1.4)
        }
    }
}
