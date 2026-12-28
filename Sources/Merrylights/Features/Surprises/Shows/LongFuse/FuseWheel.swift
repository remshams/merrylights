import MerryCore
import SwiftUI

/// The firework wheel in the box, and all the sparks of the box.
extension LongFuseShow {
    struct Wheel {
        var center: CGPoint
        var rotation: Double
        /// Turns whoever runs in it, so that the rim it rolls on is below the feet.
        var tilt = 0.0
        /// How far it has unfolded, from 0 to 1.
        var size = 1.0
    }

    static func hub(_ set: StageSet) -> CGPoint {
        CGPoint(x: boxX(set), y: boxTop(set) - 16 - FuseCrate.wheelRadius)
    }

    /// The turn of the wheel on its post, faster and faster.
    private static func spin(at time: Double) -> Double {
        let age = max(0, time - boards)
        return 2.4 * age + 2.4 * age * age
    }

    /// How far the post bends to the side under it.
    private static func wobble(at time: Double) -> CGFloat {
        let age = max(0, time - boards - 0.6)
        return 17 * age * sin(age * 8)
    }

    /// How far it has sunk with the cracks in the post.
    private static func sunk(at time: Double) -> CGFloat {
        cracks.map { 9 * StageSet.ease($0, $0 + 0.08, at: time) }.reduce(0, +)
    }

    static func wheel(at time: Double, _ set: StageSet) -> Wheel {
        let radius = FuseCrate.wheelRadius
        let hub = hub(set)
        let ground = set.ground - radius
        /// Beside the box, on the right and on the left.
        let beside = FuseCrate.width / 2 + radius + 4
        switch time {
        case ..<boards:
            // It unfolds in the smoke.
            let rise = StageSet.progress(bursts + 0.1, bursts + 0.6, at: time)
            let bounce = 1 - pow(1 - rise, 3) + 0.25 * sin(rise * .pi) * rise
            let start = boxTop(set) + radius + 20
            return Wheel(
                center: CGPoint(x: hub.x, y: start + (hub.y - start) * bounce), rotation: 0,
                size: 0.2 + 0.8 * StageSet.ease(bursts + 0.15, bursts + 0.6, at: time))
        case ..<drops:
            let sway = wobble(at: time)
            return Wheel(
                center: CGPoint(x: hub.x + sway, y: hub.y + abs(sway) * 0.3 + sunk(at: time)), rotation: spin(at: time))
        case ..<rolls:
            let fall = StageSet.progress(drops, rolls, at: time)
            return Wheel(
                center: CGPoint(
                    x: hub.x + wobble(at: drops) * (1 - fall) + beside * fall,
                    y: hub.y + sunk(at: drops) * (1 - fall) + (ground - hub.y) * fall * fall - 80 * sin(fall * .pi)),
                rotation: spin(at: time))
        case ..<crashes:
            let loop = ScreenLoop(size: set.size, inset: radius, radius: 40)
            let part = StageSet.progress(rolls, crashes, at: time)
            let travel = (loop.length - 2 * beside) * part * (0.8 + 0.2 * part)
            let place = loop.place(at: loop.length - beside - travel)
            return Wheel(
                center: place.point, rotation: spin(at: rolls) + travel / radius, tilt: place.heading + .pi)
        default:
            // It bounces off the box and rolls away.
            let age = time - crashes
            let way = StageSet.progress(crashes, slips, at: time)
            let back = (hub.x - beside + radius + 40) * way * (0.35 + 0.65 * way)
            return Wheel(
                center: CGPoint(x: hub.x - beside - back, y: ground - 40 * abs(sin(age * 7)) * exp(-age * 4)),
                rotation: spin(at: rolls) - back / radius)
        }
    }

    /// The wheel and, while it runs in there, the mouse.
    static func wheel(_ set: StageSet, _ route: FuseRoute, _ context: GraphicsContext) {
        let wheel = wheel(at: set.time, set)
        guard wheel.center.x > -FuseCrate.wheelRadius - 40 else { return }
        var frame = context
        frame.translateBy(x: wheel.center.x, y: wheel.center.y)
        frame.scaleBy(x: wheel.size, y: wheel.size)
        FuseCrate.drawWheelBack(rotation: wheel.rotation, in: frame)
        if (boards..<crashes).contains(set.time) { mouse(set, route, context) }
        FuseCrate.drawWheelFront(rotation: wheel.rotation, in: frame)
    }

    // MARK: Sparks

    static func addSky(_ set: StageSet, to batch: inout SpriteBatch) {
        guard set.time > bursts else { return }
        let stage = Mirror(set)
        let gravity: CGFloat = 760
        let reach = min(set.size.height * 0.62, 640)
        for side in [-1.0, 1] {
            let jet = SparkJet(
                start: bursts + 0.1, end: drops + 0.1, rate: 1000, swells: 0.5, fades: 0.9, life: 2,
                speed: (2 * gravity * reach).squareRoot(),
                spread: 0.34, trail: 0.22, thickness: 1.8, light: 0.6, gravity: gravity, salt: side < 0 ? 840 : 850,
                colors: side < 0 ? [SparkJet.gold, pink, rose, pink] : [SparkJet.gold, green, mint, green])
            jet.add(set, to: &batch) { _ in
                let mouth = tube(side, set)
                return stage.nozzle(CGPoint(x: mouth.x, y: mouth.y - 40), -.pi / 2 + side * lean)
            }
        }
        // All at once, once.
        SparkJet(
            start: bursts, end: bursts + 0.3, rate: 700, swells: 0.05, fades: 0.1, life: 1.1,
            speed: (2 * gravity * reach).squareRoot(), spread: 0.8, trail: 0.2, light: 0.7, gravity: gravity, salt: 830,
            colors: [SparkJet.gold, SparkJet.silver]
        ).add(set, to: &batch) { _ in stage.nozzle(CGPoint(x: boxX(set), y: boxTop(set)), -.pi / 2) }
        flare(set, to: &batch)
        // The tubes of the wheel would light up a place each time they pass, and it rolls fast. So the sparks leave the
        // whole rim, evenly spread, and its light is steady (ADR 0005).
        let rate = 1800.0
        SparkJet(
            start: boards - 0.15, end: crashes, rate: rate, swells: 0.4, fades: 0.2, life: 0.75, speed: 400,
            spread: 0.2,
            trail: 0.26, thickness: 1.9, light: 0.36, gravity: 260, salt: 860,
            colors: [SparkJet.gold, orange, blue]
        ).add(set, to: &batch) { time in
            let center = wheel(at: time, set).center
            let angle = SparkJet.even(Int((time * rate).rounded()), over: 23, 867) * 2 * .pi
            return stage.nozzle(
                CGPoint(
                    x: center.x + cos(angle) * FuseCrate.wheelRadius, y: center.y + sin(angle) * FuseCrate.wheelRadius),
                angle + .pi / 2)
        }
    }

    /// What the last rocket has in it.
    static let finale = Fireworks.Rocket(x: 0.5, seed: 30, scale: 1.5)

    /// The fire of the last rocket, and its burst.
    private static func flare(_ set: StageSet, to batch: inout SpriteBatch) {
        let stage = Mirror(set)
        SparkJet(
            start: bang, end: blooms, rate: 600, swells: 0.1, fades: 0.2, life: 0.6, speed: 260, spread: 0.4,
            trail: 0.14, light: 0.6, gravity: 160, salt: 890, colors: [SparkJet.gold, orange]
        ).add(set, to: &batch) { stage.nozzle(escaping(at: $0, set).place, .pi / 2) }
        // It has climbed already, so only the burst is left to do.
        guard set.time > blooms else { return }
        Fireworks.add(finale, age: Fireworks.rise + set.time - blooms, size: set.size, to: &batch)
    }

    private static let pink = Color(hex: 0xFF3D96).components
    private static let rose = Color(hex: 0xFF86B8).components
    private static let mint = Color(hex: 0x74DDA0).components
    private static let green = Color(hex: 0x12B565).components
    private static let blue = Color(hex: 0x2F86F0).components
    private static let orange = Color(hex: 0xFF8A1E).components

    /// The sprites have no `mirrored` context, so each spark starts on the mirrored side.
    private struct Mirror {
        let set: StageSet
        init(_ set: StageSet) { self.set = set }

        func nozzle(_ point: CGPoint, _ angle: Double) -> (point: CGPoint, angle: Double) {
            (CGPoint(x: set.x(point.x), y: point.y), set.isMirrored ? .pi - angle : angle)
        }
    }

    /// How far the fountains lean to the side, in radians.
    static let lean = 0.26

    /// Where the tube of a fountain stands in the box.
    static func tube(_ side: Double, _ set: StageSet) -> CGPoint {
        let up = set.ease(bursts, bursts + 0.25) * (1 - set.ease(crashes, crashes + 0.18))
        return CGPoint(x: boxX(set) + side * 56, y: boxTop(set) + 60 * (1 - up))
    }
}
