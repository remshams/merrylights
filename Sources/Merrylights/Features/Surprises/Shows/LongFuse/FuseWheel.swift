import MerryCore
import SwiftUI

/// The firework wheel in the box.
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
}
