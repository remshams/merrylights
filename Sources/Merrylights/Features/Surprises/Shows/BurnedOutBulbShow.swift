import MerryCore
import SwiftUI

/// One bulb dies, the whole string goes dark, and an elf comes down on a rope to change it.
enum BurnedOutBulbShow: SurpriseShow {
    static let stills = [(name: "burned-out-bulb", time: 8.3)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.elf, variant: 0, isLit: true, in: box) }

    private static let dark = 2.4
    private static let arrival = 5.5
    private static let removal = 7.6
    private static let replacement = 10.2
    private static let lightsOn = 11.2
    private static let departure = 13.6

    /// The charm on the top side that breaks, about a third along the way.
    private static func broken(_ set: StageSet) -> HungCharm? {
        let top = set.garland?.charms.filter(\.dangles) ?? []
        let lights = top.filter(\.charm.isLight)
        let candidates = lights.isEmpty ? top : lights
        guard !candidates.isEmpty else { return nil }
        return candidates[(candidates.count / 3 + set.seed % 5) % candidates.count]
    }

    static func effects(_ set: StageSet) -> GarlandEffects {
        var effects = GarlandEffects()
        guard let broken = broken(set) else { return effects }
        switch set.time {
        case ..<dark:
            // The lights get weaker and never flicker. A flicker would add to the flashes of the pattern and go past
            // the limit that protects photosensitive eyes.
            effects.power = 1 - 0.98 * set.ease(0.3, dark)
        case ..<lightsOn: effects.power = 0.02
        default: effects.power = set.ease(lightsOn, lightsOn + 0.5)
        }
        if set.time < removal, set.time > 0.6 { effects.brokenOrder = broken.order }
        return effects
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        guard let charm = broken(set), let size = set.garland?.charmSize else { return }
        let bulb = charm.center(size: size)
        if set.time > dark, set.time < removal { smoke(from: bulb, size: size, set, context) }
        if set.time > lightsOn { sparks(from: bulb, set, context) }

        let comingDown = set.ease(3.4, arrival)
        let goingUp = set.ease(departure, set.duration - 0.4)
        let height = -130 + (comingDown - goingUp) * (bulb.y + 178)
        let sway = sin(set.time * 2.1) * 0.09 * (1 + 2 * goingUp)
        guard set.time > 3.3 else { return }
        var elf = context
        elf.translateBy(x: bulb.x + size * 0.9 + 22, y: -10)
        elf.rotate(by: .radians(sway))
        elf.ink(.line([(0, 0), (0, height - 24)]), 3.4, Paint.crust.darker(0.3))
        elf.ink(.line([(0, 0), (0, height - 24)]), 1.6, Color(hex: 0xE2C08D))
        elf.translateBy(x: 0, y: height)
        drawElf(set, in: elf)
    }

    private static func drawElf(_ set: StageSet, in context: GraphicsContext) {
        let isWorking = set.time > arrival && set.time < lightsOn
        let isCheering = set.time >= lightsOn
        let kick = sin(set.time * (isCheering ? 9 : 3)) * (isCheering ? 6 : 2.5)
        func limb(_ points: [(CGFloat, CGFloat)], _ color: Color, _ width: CGFloat = 7) {
            context.tube(.curve(points), width, color, edge: width + 3)
        }
        limb([(-5, 34), (-8, 48), (-10 - kick, 60)], Paint.pine)
        limb([(6, 34), (9, 48), (8 + kick, 60)], Paint.pine)
        for (x, direction) in [(-10 - kick, -1.0), (8 + kick, 1.0)] {
            context.paint(
                .blob([
                    (x - 4, 58), (x + direction * 9, 63), (x + direction * 14, 56), (x + direction * 13, 67),
                    (x - 4, 68),
                ]), Paint.cranberry)
        }
        context.paint(.blob([(-12, 8), (-15, 34), (0, 40), (15, 34), (12, 8), (0, 4)]), Paint.pine)
        context.paint(.box(-14, 25, 28, 6, round: 2), Paint.crust, outline: 1.2)
        context.paint(.box(-4, 24, 8, 8, round: 1), Paint.gold, outline: 1.2)
        // One hand holds the rope.
        limb([(10, 12), (17, 0), (2, -24)], Paint.pine, 6)
        context.ball(1, -25, 4.5, Paint.skin, outline: 1.2)
        let reach = set.ease(arrival, arrival + 0.8) - set.ease(lightsOn - 0.4, lightsOn + 0.1)
        let twist = isWorking ? sin(set.time * 12) * 2 : 0
        let wave = isCheering ? sin(set.time * 8) * 7 : 0
        let hand = CGPoint(x: -20 - 16 * reach + twist, y: 26 - 26 * reach - (isCheering ? 40 : 0) + wave)
        limb([(-10, 12), (-18, 16 - (isCheering ? 10 : 0)), (hand.x, hand.y)], Paint.pine, 6)
        if set.time > removal, set.time < replacement {
            // The old bulb goes over the shoulder, the new one comes out of the pocket.
            let throwing = set.progress(removal, removal + 1.3)
            if throwing < 1 {
                let x = hand.x - throwing * 190
                let y = hand.y - sin(throwing * .pi) * 60 + throwing * throwing * 520
                context.picture(at: CGPoint(x: x, y: y), size: 34, angle: -throwing * 12) { box in
                    CharmArt.draw(.standardBulb, variant: 0, isLit: false, in: box)
                    box.fill(
                        .blob([(24, 22), (20, 40), (32, 58), (44, 40), (40, 22)]), with: .color(.black.opacity(0.55)))
                }
            } else {
                context.picture(at: CGPoint(x: hand.x, y: hand.y + 12), size: 30) {
                    CharmArt.draw(.standardBulb, variant: 1, isLit: false, in: $0)
                }
            }
        }
        context.ball(hand.x, hand.y, 4.5, Paint.skin, outline: 1.2)
        context.picture(at: CGPoint(x: 0, y: -12), size: 46) {
            CharmArt.draw(.elf, variant: 0, isLit: isCheering, in: $0)
        }
    }

    private static func smoke(from point: CGPoint, size: CGFloat, _ set: StageSet, _ context: GraphicsContext) {
        for index in 0..<7 {
            let age = (set.time * 0.7 + Double(index) / 7 * 1.6).truncatingRemainder(dividingBy: 1.6)
            let x = point.x + sin(age * 4 + Double(index)) * 8
            let radius = 4 + age * 12
            context.fill(
                .circle(x, point.y + size * 0.3 - age * 40, radius), with: .color(.gray.opacity(0.4 * (1 - age / 1.6))))
        }
    }

    private static func sparks(from point: CGPoint, _ set: StageSet, _ context: GraphicsContext) {
        let age = set.time - lightsOn
        guard age < 1.2 else { return }
        for index in 0..<26 {
            let angle = scatter(index, 9) * 2 * .pi
            let distance = (40 + scatter(index, 10) * 90) * (1 - exp(-age * 4))
            let x = point.x + cos(angle) * distance
            let y = point.y + sin(angle) * distance + age * age * 60
            context.fill(
                .star(x, y, outer: 6, inner: 2, points: 4), with: .color(Paint.gold.lighter(0.3).opacity(1 - age / 1.2))
            )
        }
    }
}
