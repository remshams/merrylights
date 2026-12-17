import MerryCore
import SwiftUI

/// Present drone: Santa's delivery drone wobbles in with a parcel, flies too high and bumps into the garland. It spins,
/// recovers, drops the present and flies off relieved.
enum DroneShow: SurpriseShow {
    static let stills = [(name: "drone", time: 2.0), (name: "drone-2", time: 4.0)]

    static func emblem(_ box: GraphicsContext) {
        var drone = box
        drone.translateBy(x: 32, y: 23)
        drone.scaleBy(x: 0.21, y: 0.21)
        figure(Look(), time: 0.2, in: drone)
        box.ink(.line([(32, 31), (32, 35)]), 1.2, Paint.warm)
        box.picture(at: CGPoint(x: 32, y: 47), size: 26) { CharmArt.draw(.present, variant: 0, isLit: true, in: $0) }
    }

    private enum Mood { case calm, alarmed, dizzy, relieved }

    private struct Look {
        var mood = Mood.calm
        var hasSweat = false
        var isGreen = false
    }

    private static let climbs = 2.6
    private static let bumps = 3.6
    private static let recovers = 5.2
    private static let drops = 7.6
    private static let relief = 8.9
    private static let leaves = 12.9
    /// The status LED goes on and off in this many seconds, slow enough for ADR 0005.
    private static let blinkPeriod = 0.7

    private static let scale: CGFloat = 1.7
    private static let stringLength: CGFloat = 64
    private static let presentSize: CGFloat = 62
    /// How far below the drone the winch sits.
    private static let winchDrop: CGFloat = 28
    /// How far the present hangs up into its string, so the string ends inside the present.
    private static let hang: CGFloat = 4
    private static let bounce: CGFloat = 100

    private struct Flight {
        var x: CGFloat
        var y: CGFloat
        var tilt: Double
        /// How far the present on its string swings out, and the same angle for the string itself.
        var swing: Double
    }

    /// Where the drone is at a moment. It lives in its own function so the stars and the present can ask for the
    /// place at the bump and at the drop.
    private static func place(_ set: StageSet, at time: Double) -> Flight {
        let width = set.size.width
        let height = set.size.height
        let hoverX = bumpX(set) - 30
        let middle = height * 0.5
        let high: CGFloat = 150
        let low = height * 0.34
        let dropY = height * 0.55
        let age = max(0, time - bumps)

        var x =
            -330 + (hoverX + 330) * StageSet.ease(0, climbs, at: time) + 30
            * StageSet.progress(climbs, bumps, at: time)
        var y = middle
        if time < bumps {
            let climb = StageSet.progress(climbs, bumps, at: time)
            y = middle + (high - middle) * climb * climb + 16 * sin(time * 3.1) * (1 - climb)
        } else if time < recovers {
            let drop = 1 - pow(1 - StageSet.progress(bumps, recovers, at: time), 3)
            y = high + (low - high) * drop + sin(age * 7) * 12 * exp(-age)
            x = bumpX(set) + 45 * sin(age * 4) * exp(-age * 1.2)
        } else {
            // The hover starts where the wobble after the bump ends, then takes over.
            let end = recovers - bumps
            let settle = StageSet.ease(recovers, recovers + 0.8, at: time)
            let endX = bumpX(set) + 45 * sin(end * 4) * exp(-end * 1.2)
            let endY = low + sin(end * 7) * 12 * exp(-end)
            let hoverY =
                low + (dropY - low) * StageSet.ease(recovers, drops - 0.2, at: time) + sin(time * 3.1) * 12
            let hoverX = bumpX(set) + 25 * sin(time * 1.9)
            y = endY + (hoverY - endY) * settle
            x = endX + (hoverX - endX) * settle
        }
        if time > relief {
            let away = StageSet.progress(relief, leaves, at: time)
            y -= 150 * StageSet.smooth(away)
            x += (width + 320 - x) * away * away
        }

        let calm = time < recovers ? 1 : 1 - 0.65 * StageSet.ease(recovers, drops, at: time)
        var tilt = (0.14 * sin(time * 4.7) + 0.06 * sin(time * 7.9)) * calm
        tilt += 4 * .pi * StageSet.ease(bumps + 0.02, bumps + 1.5, at: time)
        tilt += 0.2 * StageSet.ease(relief, relief + 0.8, at: time)
        var swing = 0.16 * sin(time * 3.3 + 1) * calm + 0.2 * (1 - StageSet.progress(0, climbs, at: time))
        swing += 0.9 * exp(-age * 0.8) * sin(age * 5)
        swing += 0.4 * StageSet.ease(relief, relief + 1, at: time)
        return Flight(x: x, y: y, tilt: tilt, swing: swing)
    }

    private static func bumpX(_ set: StageSet) -> CGFloat { set.size.width * 0.4 + 30 }

    static func effects(_ set: StageSet) -> GarlandEffects {
        let spot = CGPoint(x: set.x(bumpX(set)), y: StageSet.garlandHeight)
        let direction: Double = set.isMirrored ? 1 : -1
        switch set.time {
        case (bumps - 0.05)..<(bumps + 0.4):
            return GarlandEffects(pushes: [.init(center: spot, reach: 520, strength: 150 * direction)])
        case (bumps + 0.4)..<(bumps + 1.2):
            return GarlandEffects(pushes: [.init(center: spot, reach: 520, strength: -60 * direction)])
        default:
            return GarlandEffects()
        }
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let stage = set.mirrored(context)
        let time = set.time
        let flight = place(set, at: time)
        var look = Look()
        switch time {
        case ..<(climbs + 0.4): look.mood = .calm
        case ..<bumps: look.mood = .alarmed
        case ..<(bumps + 1.6): look.mood = .dizzy
        case ..<drops: look.mood = .calm
        default:
            look.mood = .relieved
            look.hasSweat = time < drops + 1.2
        }
        look.isGreen = time > drops

        let hasPresent = time < drops
        if !hasPresent { falling(set, stage) }
        var drone = stage
        drone.translateBy(x: flight.x, y: flight.y)
        drone.rotate(by: .radians(flight.tilt))
        drone.scaleBy(x: scale, y: scale)
        hanging(hasPresent: hasPresent, swing: flight.swing - flight.tilt, time: time, in: drone)
        figure(look, time: time, in: drone)
        if time > bumps, time < bumps + 1.2 { burst(set, stage) }
        if time > bumps + 0.3, time < bumps + 1.8 { orbit(set, flight, stage) }
    }

    // MARK: The present

    /// The string and, until the drop, the present.
    private static func hanging(hasPresent: Bool, swing: Double, time: Double, in context: GraphicsContext) {
        var hook = context
        hook.translateBy(x: 0, y: winchDrop)
        hook.rotate(by: .radians(swing))
        let length = stringLength - 34 * StageSet.ease(drops, drops + 0.5, at: time)
        hook.tube(.line([(0, 0), (0, length)]), 1.6, Paint.warm, edge: 3.6)
        if hasPresent {
            hook.picture(at: CGPoint(x: 0, y: length + presentSize / 2 - hang), size: presentSize) {
                CharmArt.draw(.present, variant: 0, isLit: true, in: $0)
            }
        } else {
            hook.ball(0, length, 3.6, Paint.gold, outline: 1.2)
        }
    }

    /// After the drop the present falls, bounces once and stays.
    private static func falling(_ set: StageSet, _ context: GraphicsContext) {
        let release = place(set, at: drops)
        let size = presentSize * scale
        // The present hangs from the winch, which turns with the drone, on a string that points along the swing.
        let reach = (stringLength + presentSize / 2 - hang) * scale
        let winch = winchDrop * scale
        let start = CGPoint(
            x: release.x - winch * sin(release.tilt) - reach * sin(release.swing),
            y: release.y + winch * cos(release.tilt) + reach * cos(release.swing))
        let rest = set.ground - 80
        let fall = max(0.1, (rest - start.y) / 380)
        let age = set.time - drops
        var y = rest
        var squash = 0.0
        if age < fall {
            y = start.y + (rest - start.y) * (age / fall) * (age / fall)
        } else if age < fall + 0.5 {
            let hop = (age - fall) / 0.5
            y = rest - bounce * 4 * hop * (1 - hop)
            squash = max(0, 1 - hop * 6) * 0.2
        }
        let opacity = 1 - set.progress(set.duration - 1.2, set.duration - 0.2)
        var faded = context
        faded.opacity *= opacity
        var present = faded
        let x = start.x
        present.fill(.oval(x, set.ground - 34, 90, 14), with: .color(Paint.shade.opacity(0.9)))
        present.translateBy(x: x, y: y + size * squash / 2)
        present.scaleBy(x: 1 + squash, y: 1 - squash)
        present.picture(
            at: .zero, size: size, angle: 0.35 * StageSet.ease(0, fall + 0.5, at: age) - 0.1
        ) { CharmArt.draw(.present, variant: 0, isLit: true, in: $0) }
        if age > fall, age < fall + 0.9 { dust(at: CGPoint(x: x, y: set.ground - 38), age: age - fall, faded) }
    }

    private static func dust(at point: CGPoint, age: Double, _ context: GraphicsContext) {
        for index in 0..<8 {
            let side: CGFloat = index.isMultiple(of: 2) ? 1 : -1
            let reach = (20 + scatter(index, 520) * 40) * age * 3
            let radius = 6 + age * 14 + scatter(index, 521) * 5
            let center = CGPoint(x: point.x + side * reach, y: point.y - age * 20 * scatter(index, 522))
            context.fill(.circle(center.x, center.y, radius), with: .color(.white.opacity(0.9 * (1 - age / 0.9))))
        }
    }

    // MARK: Stars

    private static func burst(_ set: StageSet, _ context: GraphicsContext) {
        let age = set.time - bumps
        let start = place(set, at: bumps)
        for index in 0..<9 {
            let angle = .pi * (0.05 + 0.9 * scatter(index, 530))
            let distance = 30 + age * (120 + scatter(index, 531) * 160)
            let point = CGPoint(x: start.x + cos(angle) * distance, y: 40 + sin(angle) * distance * 0.8)
            context.fill(
                .star(point.x, point.y, outer: 16, inner: 6.4),
                with: .color((index.isMultiple(of: 2) ? Paint.gold : Color.white).opacity(1 - age / 1.2)))
        }
    }

    /// A few stars circle the dizzy drone.
    private static func orbit(_ set: StageSet, _ flight: Flight, _ context: GraphicsContext) {
        let fade = sin(set.progress(bumps + 0.3, bumps + 1.8) * .pi)
        for index in 0..<3 {
            let angle = set.time * 6 + Double(index) * 2 * .pi / 3
            let point = CGPoint(x: flight.x + cos(angle) * 170, y: flight.y - 90 * scale + sin(angle) * 30)
            context.fill(
                .star(point.x, point.y, outer: 13, inner: 5.2), with: .color(Paint.gold.opacity(fade)))
        }
    }

    // MARK: The drone

    private static func rotor(
        _ x: CGFloat, _ y: CGFloat, radius: CGFloat, _ context: GraphicsContext
    ) {
        context.paint(.box(x - 6, y - 2, 12, 12, round: 4), Paint.iron, outline: 1.2)
        let blur = Path.oval(x, y - 5, radius * 2, radius * 0.26)
        context.fill(blur, with: .color(Paint.ice.opacity(0.55)))
        context.fill(.oval(x, y - 5, radius * 1.5, radius * 0.17), with: .color(.white.opacity(0.5)))
        context.ink(blur, 1, Paint.frost.opacity(0.7))
        context.ball(x, y - 5, 2.6, Paint.iron, outline: 0.8)
    }

    /// The drone seen from the front, with a Santa hat. The origin is the middle of the body.
    private static func figure(_ look: Look, time: Double, in context: GraphicsContext) {
        for side in [-1.0, 1.0] {
            context.tube(.line([(side * 30, -14), (side * 76, -34)]), 6, Paint.iron.lighter(0.1), edge: 9)
            rotor(side * 76, -34, radius: 40, context)
        }
        for side in [-1.0, 1.0] {
            context.tube(.curve([(side * 28, 20), (side * 36, 34)]), 5, Paint.iron, edge: 8)
            context.tube(.line([(side * 22, 36), (side * 52, 36)]), 5, Paint.iron, edge: 8)
        }
        context.paint(.box(-6, 20, 12, 10, round: 3), Paint.iron, outline: 1.2)
        for side in [-1.0, 1.0] {
            context.tube(.line([(side * 34, 0), (side * 94, -6)]), 7, Paint.iron.lighter(0.1), edge: 10)
        }
        context.paint(.box(-48, -24, 96, 48, round: 20), Paint.snow)
        context.paint(.box(-40, 14, 80, 6, round: 3), Paint.cranberry, outline: 1)
        context.paint(.box(-33, -13, 66, 30, round: 12), Color(hex: 0x232A40), outline: 1.3)
        face(look.mood, time: time, in: context)
        if look.hasSweat {
            let drip = StageSet.progress(drops, drops + 1.2, at: time)
            context.fill(
                .blob([(-42, -26 + drip * 10), (-46, -18 + drip * 10), (-42, -12 + drip * 10), (-38, -18 + drip * 10)]),
                with: .color(Paint.frost))
        }
        led(look, time: time, in: context)
        hat(time: time, in: context)
        for side in [-1.0, 1.0] { rotor(side * 94, -6, radius: 50, context) }
    }

    private static func led(_ look: Look, time: Double, in context: GraphicsContext) {
        let isOn = (time / blinkPeriod).truncatingRemainder(dividingBy: 1) < 0.5
        let color = look.isGreen ? Color(hex: 0x2ED36B) : Color(hex: 0xFF3030)
        context.ball(36, -17, 4.4, isOn ? color.lighter(0.25) : color.darker(0.5), outline: 1)
        if isOn { context.glow(at: CGPoint(x: 36, y: -17), radius: 26, color: color, strength: 0.8) }
    }

    private static func hat(time: Double, in context: GraphicsContext) {
        var hat = context
        hat.translateBy(x: -8, y: -23)
        hat.rotate(by: .radians(-0.16))
        let bob = sin(time * 6.5) * 3
        hat.paint(
            .blob([(-17, -6), (-12, -26), (2, -42), (18, -47 + bob * 0.4), (28, -38 + bob), (17, -27), (17, -6)]),
            Paint.cranberry)
        hat.ball(28, -36 + bob, 7, Paint.snow, outline: 1.3)
        hat.paint(.box(-22, -9, 44, 12, round: 6), Paint.snow, outline: 1.3)
    }

    private static func face(_ mood: Mood, time: Double, in context: GraphicsContext) {
        let glow = Color(hex: 0x7FE8FF)
        for side in [-1.0, 1.0] {
            let x = side * 13
            switch mood {
            case .calm:
                context.fill(.oval(x, -1, 9, 12), with: .color(glow))
            case .alarmed:
                context.fill(.oval(x, -1, 12, 16), with: .color(glow))
                context.fill(.circle(x, -1, 2.6), with: .color(Color(hex: 0x232A40)))
            case .dizzy:
                context.ink(.line([(x - 5, -6), (x + 5, 4)]), 2.6, glow)
                context.ink(.line([(x + 5, -6), (x - 5, 4)]), 2.6, glow)
            case .relieved:
                context.ink(.curve([(x - 6, 2), (x, -6), (x + 6, 2)]), 2.8, glow)
            }
        }
        switch mood {
        case .calm: context.ink(.curve([(-6, 9), (0, 12), (6, 9)]), 2.2, glow)
        case .alarmed: context.fill(.oval(0, 10, 8, 10), with: .color(glow))
        case .dizzy: context.ink(.curve([(-8, 10), (-3, 7), (3, 12), (8, 9)]), 2.2, glow)
        case .relieved: context.ink(.curve([(-9, 7), (0, 15), (9, 7)]), 2.6, glow)
        }
    }
}
