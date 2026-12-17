import MerryCore
import SwiftUI

/// A toy steam train along the bottom of the screen.
enum TrainShow: SurpriseShow {
    static let stills = [(name: "train", time: 11.5)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.present, variant: 0, isLit: true, in: box) }

    private static let carLength: CGFloat = 128

    private enum Load { case presents, trees, snowman, candy }
    private static let cars: [Load] = [.presents, .snowman, .trees, .candy, .presents]

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let length = carLength * CGFloat(cars.count) + 200
        let travel = set.size.width + length + 260
        let progress = set.time / set.duration
        let engineX = progress * travel - 80
        rails(set, context)
        smoke(engineX: engineX, travel: travel, set, context)
        var train = context
        if set.isMirrored {
            train.translateBy(x: set.size.width, y: 0)
            train.scaleBy(x: -1, y: 1)
        }
        train.translateBy(x: engineX, y: set.ground - 9)
        let roll = engineX / 15
        for (index, load) in cars.enumerated() {
            let x = -150 - CGFloat(index) * carLength
            let bump = abs(sin(set.time * 6 + Double(index) * 1.1)) * 1.5
            var car = train
            car.translateBy(x: x, y: -bump)
            wagon(load, index: index, time: set.time, roll: roll, in: car)
        }
        engine(time: set.time, roll: roll, in: train)
    }

    private static func rails(_ set: StageSet, _ context: GraphicsContext) {
        var rails = context
        rails.opacity *= set.fade(0.8)
        for x in stride(from: 8, to: set.size.width, by: 26) {
            rails.paint(.box(x, set.ground - 7, 14, 6, round: 1), Paint.crust, outline: 1)
        }
        rails.ink(.line([(0, set.ground - 8), (set.size.width, set.ground - 8)]), 3.4)
        rails.ink(.line([(0, set.ground - 8.5), (set.size.width, set.ground - 8.5)]), 1.4, Color(hex: 0xB8C4D4))
    }

    private static func smoke(engineX: CGFloat, travel: CGFloat, _ set: StageSet, _ context: GraphicsContext) {
        let perSecond = 4.0
        let life = 3.4
        let newest = Int(set.time * perSecond)
        for puff in max(0, newest - Int(life * perSecond))...newest {
            let born = Double(puff) / perSecond
            let age = set.time - born
            guard age >= 0, age < life else { continue }
            let x = set.x(born / set.duration * travel - 106 - age * 22)
            let y = set.ground - 112 - age * 44
            let radius = 9 + age * 15
            let fade = 1 - age / life
            context.fill(.circle(x, y, radius), with: .color(Color(hex: 0xC9D6E6).opacity(0.8 * fade)))
            context.fill(
                .circle(x - radius * 0.2, y - radius * 0.25, radius * 0.72), with: .color(.white.opacity(0.85 * fade)))
        }
    }

    private static func wheel(_ x: CGFloat, _ radius: CGFloat, roll: Double, _ context: GraphicsContext) {
        context.paint(.circle(x, -radius, radius), Paint.iron)
        context.ink(.circle(x, -radius, radius * 0.72), 2, Paint.cranberry)
        for spoke in 0..<3 {
            let angle = roll * 15 / radius + Double(spoke) * .pi / 3
            let (dx, dy) = (cos(angle) * radius * 0.7, sin(angle) * radius * 0.7)
            context.ink(.line([(x - dx, -radius - dy), (x + dx, -radius + dy)]), 1.8, Paint.gold)
        }
        context.ball(x, -radius, radius * 0.25, Paint.gold, outline: 1)
    }

    private static func engine(time: Double, roll: Double, in context: GraphicsContext) {
        context.ink(.line([(-92, -16), (-70, -16)]), 5)
        context.paint(.box(-76, -96, 46, 74, round: 4), Paint.cranberry)
        context.paint(.box(-83, -104, 60, 10, round: 5), Paint.forest)
        context.paint(.box(-68, -86, 30, 26, round: 4), Paint.warm)
        context.picture(at: CGPoint(x: -53, y: -72), size: 30) {
            CharmArt.draw(.elf, variant: 0, isLit: time.truncatingRemainder(dividingBy: 2) < 1, in: $0)
        }
        context.ink(.box(-68, -86, 30, 26, round: 4), 2)
        context.paint(.box(-34, -66, 74, 42, round: 14), Paint.pine)
        for x in [-16.0, 8] { context.paint(.box(x, -67, 6, 44, round: 1), Paint.gold, outline: 1) }
        context.paint(.polygon([(16, -64), (14, -94), (10, -104), (36, -104), (32, -94), (30, -64)]), Paint.iron)
        context.paint(.box(8, -108, 30, 7, round: 3), Paint.cranberry)
        context.paint(.blob([(-10, -66), (-10, -78), (-2, -84), (6, -78), (6, -66)]), Paint.gold)
        context.ball(42, -45, 9, Paint.warm)
        context.glow(at: CGPoint(x: 52, y: -45), radius: 62, color: Paint.warm, strength: 0.9)
        context.paint(.box(-80, -30, 126, 12, round: 3), Paint.wine)
        context.paint(.polygon([(44, -28), (64, -2), (40, -2)]), Paint.gold)
        // A wreath on the boiler.
        context.tube(.circle(-5, -45, 11), 5.4, Paint.pine.lighter(0.15), edge: 8)
        for index in 0..<6 {
            let angle = Double(index) * .pi / 3
            context.fill(.circle(-5 + cos(angle) * 11, -45 + sin(angle) * 11, 2), with: .color(Color(hex: 0xFF4257)))
        }
        wheel(-56, 18, roll: roll, context)
        wheel(-14, 18, roll: roll, context)
        wheel(26, 12, roll: roll, context)
        let crank = roll * 15 / 18
        let (dx, dy) = (cos(crank) * 10, -18 + sin(crank) * 10)
        context.tube(.line([(-56 + dx, dy), (-14 + dx, dy)]), 3.4, Color(hex: 0xC7D2E0), edge: 6)
    }

    private static func wagon(_ load: Load, index: Int, time: Double, roll: Double, in context: GraphicsContext) {
        func charm(_ kind: CharmKind, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, variant: Int = 0, angle: Double = 0)
        {
            let isLit = (time * 0.8 + Double(index) * 0.3).truncatingRemainder(dividingBy: 1) < 0.5
            context.picture(at: CGPoint(x: x, y: y), size: size, angle: angle) {
                CharmArt.draw(kind, variant: variant, isLit: isLit, in: $0)
            }
        }
        switch load {
        case .presents:
            charm(.present, -22, -62, 46, variant: index)
            charm(.present, 22, -60, 42, variant: index + 1)
            charm(.present, 0, -92, 36, variant: index + 2, angle: 0.08)
        case .trees:
            charm(.tree, -26, -76, 70)
            charm(.tree, 26, -76, 70)
            charm(.tree, 0, -82, 82)
        case .snowman:
            charm(.snowman, 2, -78, 84)
        case .candy:
            charm(.candyCane, -28, -70, 60, angle: -0.2)
            charm(.candyCane, 4, -74, 64)
            charm(.gingerbread, 32, -68, 50)
        }
        let color = [Paint.cranberry, Color(hex: 0x2D6BD8), Paint.pine, Paint.gold, Paint.cranberry][index % 5]
        context.ink(.line([(44, -16), (84, -16)]), 5)
        context.paint(.polygon([(-54, -46), (54, -46), (48, -18), (-48, -18)]), color)
        context.ink(.curve([(-48, -42), (-24, -33), (0, -42), (24, -33), (48, -42)]), 1.6, Paint.forest)
        for (light, x) in [-36.0, -24, -12, 12, 24, 36].enumerated() {
            let isOn = (Int(time * 2) + light).isMultiple(of: 2)
            let color = CharmArt.bulbColors[light % CharmArt.bulbColors.count]
            context.ball(x, -35, 3.2, isOn ? color.lighter(0.3) : color.darker(0.4), outline: 0.8)
        }
        wheel(-30, 11, roll: roll, context)
        wheel(30, 11, roll: roll, context)
    }
}
