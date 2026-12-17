import MerryCore
import SwiftUI

/// Weihnachtspyramide: a candle pyramid rises. The candle heat slowly gets the propeller going and the tiers start to turn.
enum CandlePyramidShow: SurpriseShow {
    static let stills = [(name: "candle-pyramid", time: 12.5), (name: "candle-pyramid-2", time: 5.2)]

    private static let rises = 2.4
    private static let firstCandle = 2.8
    private static let candleGap = 0.5
    private static let candleFade = 1.0
    private static let spinStarts = 3.4
    private static let fullSpeed = 12.5
    private static let candlesFade = 14.0
    private static let spinSlows = 14.4
    private static let spinStops = 17.2
    private static let sinks = 16.4
    /// Radians a second for the propeller at full speed.
    private static let topSpeed = 7.5
    /// The tiers turn slower than the propeller, as in the real thing.
    private static let tierShare = 0.28

    private static let baseRadius: CGFloat = 140
    private static let baseThickness: CGFloat = 12
    /// How flat the discs look. Their height is this share of their width.
    private static let tilt: CGFloat = 0.22
    private static let baseTop = baseRadius * tilt + baseThickness
    private static let tiers: [(radius: CGFloat, top: CGFloat, scale: CGFloat, figures: [Figure])] = [
        (104, 136, 1.02, [.mary, .crib, .joseph, .sheep, .shepherd, .sheep]),
        (72, 232, 0.85, [.angel, .angel, .angel, .angel]),
    ]
    private static let tierThickness: CGFloat = 9
    private static let propellerHeight: CGFloat = 316
    private static let bladeLength: CGFloat = 80
    private static let bladeCount = 6
    private static let propellerTilt: CGFloat = 0.3
    private static let candleCount = 7
    private static let candleHeight: CGFloat = 30
    /// Below the screen's edge, the height of the pyramid and some more.
    private static let hideDepth: CGFloat = 440

    private static let lightWood = Color(hex: 0xEBC088)
    private static let wood = Color(hex: 0xC99557)
    private static let darkWood = Color(hex: 0x8A5A33)
    private static let blue = Color(hex: 0x2D6BD8)

    private enum Figure { case mary, joseph, crib, shepherd, sheep, angel }

    static func emblem(_ box: GraphicsContext) {
        box.ink(.line([(32, 50), (32, 9)]), 3, Paint.ink)
        box.ink(.line([(32, 50), (32, 9)]), 1.3, wood)
        box.paint(.oval(32, 52, 46, 11), wood, outline: 1.3)
        box.paint(.oval(32, 37, 32, 8), lightWood, outline: 1.3)
        box.paint(.oval(32, 24, 21, 6), lightWood, outline: 1.3)
        for (x, y, color) in [
            (22.0, 33.0, blue), (32, 36, Paint.cranberry), (42, 33, Paint.pine), (26, 21, Paint.gold),
        ] {
            box.paint(.polygon([(x - 3, y), (x + 3, y), (x + 1.5, y - 8), (x - 1.5, y - 8)]), color, outline: 1)
            box.ball(x, y - 9.5, 2.4, Paint.skin, outline: 0.9)
        }
        for x in [14.0, 50] {
            box.paint(.box(x - 2, 44, 4, 9, round: 1), Paint.snow, outline: 1)
            box.fill(.blob([(x, 37), (x - 2.2, 41), (x, 44), (x + 2.2, 41)]), with: .color(Paint.carrot))
        }
        box.fill(.oval(32, 11, 44, 9), with: .color(wood.opacity(0.35)))
        for angle in [0.4, 1.9, 3.5, 5.0] {
            let tip = (32 + 21 * cos(angle), 11 + 5 * sin(angle))
            box.paint(
                .polygon([(32, 9.5), (tip.0 - 2, tip.1 - 4), (tip.0 + 2, tip.1 + 3), (32, 12.5)]),
                angle > 3 ? Paint.cranberry : lightWood, outline: 1)
        }
        box.ball(32, 11, 3, Paint.gold, outline: 1)
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let rise = set.ease(0.2, rises)
        let sink = set.ease(sinks, set.duration - 0.2)
        var pyramid = context
        pyramid.translateBy(x: set.size.width / 2, y: set.ground + hideDepth * (1 - rise + sink))
        let turn = angle(set) * tierShare

        disc(radius: baseRadius, top: baseTop, thickness: baseThickness, in: pyramid)
        candles(set, isFront: false, in: pyramid)
        spindle(from: baseTop, to: tiers[0].top, in: pyramid)
        candles(set, isFront: true, in: pyramid)
        for (index, tier) in tiers.enumerated() {
            disc(radius: tier.radius, top: tier.top, thickness: tierThickness, in: pyramid)
            figures(tier, turn: turn, isFront: false, in: pyramid)
            spindle(from: tier.top, to: index + 1 < tiers.count ? tiers[index + 1].top : propellerHeight, in: pyramid)
            figures(tier, turn: turn, isFront: true, in: pyramid)
        }
        propeller(set, in: pyramid)
        warmAir(set, in: pyramid)
        glows(set, in: pyramid)
    }

    // MARK: Timing

    private static func flame(_ candle: Int, _ set: StageSet) -> Double {
        let start = firstCandle + Double(candle) * candleGap
        return set.ease(start, start + candleFade)
            * (1 - set.ease(candlesFade + Double(candle) * 0.08, candlesFade + 1.4))
    }

    private static func averageFlame(_ set: StageSet) -> Double {
        (0..<candleCount).reduce(0) { $0 + flame($1, set) } / Double(candleCount)
    }

    /// How fast the propeller turns: nothing at first, then more and more, then slower again.
    private static func speed(_ set: StageSet) -> Double {
        let up = set.progress(spinStarts, fullSpeed)
        let down = 1 - set.progress(spinSlows, spinStops)
        return topSpeed * up * up * down * down
    }

    /// The angle of the propeller, worked out from `speed` piece by piece because the show keeps no state.
    private static func angle(_ set: StageSet) -> Double {
        let rampUp = fullSpeed - spinStarts
        let ramped = min(max(set.time - spinStarts, 0), rampUp)
        var angle = topSpeed * ramped * ramped * ramped / (3 * rampUp * rampUp)
        angle += topSpeed * min(max(set.time - fullSpeed, 0), spinSlows - fullSpeed)
        let rampDown = spinStops - spinSlows
        let slowed = min(max(set.time - spinSlows, 0), rampDown)
        angle += topSpeed * rampDown * (1 - pow(1 - slowed / rampDown, 3)) / 3
        return angle * (set.isMirrored ? -1 : 1)
    }

    // MARK: Wood

    private static func lathe(_ profile: [(CGFloat, CGFloat)]) -> Path {
        .blob(profile + profile.reversed().map { (-$0.0, $0.1) })
    }

    private static func disc(radius: CGFloat, top: CGFloat, thickness: CGFloat, in context: GraphicsContext) {
        let height = radius * tilt
        context.paint(.oval(0, -top + thickness, radius * 2, height * 2), darkWood)
        context.paint(.box(-radius, -top, radius * 2, thickness), darkWood, outline: 0)
        context.ink(.line([(-radius, -top), (-radius, -top + thickness)]))
        context.ink(.line([(radius, -top), (radius, -top + thickness)]))
        context.paint(.oval(0, -top, radius * 2, height * 2), lightWood)
        context.ink(.oval(0, -top, radius * 1.7, height * 1.7), 2.4, Paint.cranberry.opacity(0.85))
    }

    private static func spindle(from bottom: CGFloat, to top: CGFloat, in context: GraphicsContext) {
        context.tube(.line([(0, -bottom), (0, -top)]), 10, wood, edge: 13)
        context.gloss(.box(-3.5, -top + 2, 2.5, top - bottom - 4), 0.35)
    }

    // MARK: Candles

    private static func candlePosition(_ candle: Int) -> CGPoint {
        let angle = Double(candle) / Double(candleCount) * 2 * .pi + 0.35
        let radius = baseRadius * 0.8
        return CGPoint(x: radius * cos(angle), y: -baseTop + radius * tilt * sin(angle))
    }

    private static func candles(_ set: StageSet, isFront: Bool, in context: GraphicsContext) {
        for candle in 0..<candleCount {
            let place = candlePosition(candle)
            guard (place.y > -baseTop) == isFront else { continue }
            let lit = flame(candle, set)
            var one = context
            one.translateBy(x: place.x, y: place.y)
            one.paint(.oval(0, 0, 18, 7), Paint.gold, outline: 1.2)
            one.paint(.box(-4.5, -candleHeight, 9, candleHeight, round: 2), Paint.snow, outline: 1.2)
            one.fill(.box(-4.5, -candleHeight * 0.55, 9, 5, round: 0), with: .color(Paint.cranberry))
            one.ink(.line([(0, -candleHeight), (0, -candleHeight - 3)]), 1.2)
            guard lit > 0.01 else { continue }
            // The flame sways a little and never goes out until the end.
            let sway = sin(set.time * 2.7 + Double(candle) * 1.9) * 1.2
            let size = lit * (1 + 0.06 * sin(set.time * 3.3 + Double(candle)))
            let tip = -candleHeight - 3
            one.fill(
                .blob([
                    (sway, tip - 15 * size), (-4.4 * size, tip - 5 * size), (0, tip + 1), (4.4 * size, tip - 5 * size),
                ]),
                with: .color(Paint.carrot))
            one.fill(
                .blob([
                    (sway * 0.6, tip - 8 * size), (-2.2 * size, tip - 3 * size), (0, tip), (2.2 * size, tip - 3 * size),
                ]),
                with: .color(Color(hex: 0xFFF2B0)))
        }
    }

    private static func glows(_ set: StageSet, in context: GraphicsContext) {
        let warm = Color(hex: 0xFFB347)
        for candle in 0..<candleCount {
            let place = candlePosition(candle)
            let lit = flame(candle, set)
            context.glow(
                at: CGPoint(x: place.x, y: place.y - candleHeight - 9), radius: 62, color: warm, strength: lit * 0.9)
        }
        context.glow(
            at: CGPoint(x: 0, y: -baseTop - 90), radius: 230, color: warm, strength: averageFlame(set) * 0.32)
    }

    /// The warm air that climbs from the candles to the propeller.
    private static func warmAir(_ set: StageSet, in context: GraphicsContext) {
        let heat = averageFlame(set)
        guard heat > 0.05 else { return }
        for index in 0..<12 {
            let age = (set.time * 0.4 + Double(index) / 12).truncatingRemainder(dividingBy: 1)
            let swirl = Double(index) * 2.1 + age * 3
            let radius = 90 * (1 - age) + 10 * age
            let height = baseTop + candleHeight + 20 + age * (propellerHeight - baseTop - candleHeight - 20)
            context.fill(
                .circle(radius * cos(swirl), -height + radius * tilt * sin(swirl), 2.5 + age * 3),
                with: .color(Color(hex: 0xFFE3A3).opacity(0.3 * heat * sin(age * .pi))))
        }
    }

    // MARK: Figures

    private static func figures(
        _ tier: (radius: CGFloat, top: CGFloat, scale: CGFloat, figures: [Figure]), turn: Double, isFront: Bool,
        in context: GraphicsContext
    ) {
        let ring = tier.radius * 0.78
        for (index, figure) in tier.figures.enumerated() {
            let angle = turn + Double(index) / Double(tier.figures.count) * 2 * .pi
            let depth = CGFloat(sin(angle))
            guard (depth >= 0) == isFront else { continue }
            var one = context
            one.translateBy(x: ring * CGFloat(cos(angle)), y: -tier.top + ring * tilt * depth)
            let scale = tier.scale * (1 + 0.14 * depth)
            one.scaleBy(x: scale, y: scale)
            draw(figure, in: one)
        }
    }

    private static func draw(_ figure: Figure, in context: GraphicsContext) {
        switch figure {
        case .mary:
            context.paint(.blob([(-11, -44), (-12, -56), (0, -62), (12, -56), (11, -44), (0, -40)]), Paint.snow)
            context.paint(lathe([(7, -38), (11, -28), (17, -8), (18, 0)]), blue)
            face(0, -47, radius: 7.5, in: context)
            context.ink(.curve([(-9, -52), (-5, -58), (0, -60), (5, -58), (9, -52)]), 1.2, Paint.shade)
        case .joseph:
            context.tube(.line([(17, 0), (17, -58)]), 3, darkWood, edge: 5.5)
            context.paint(lathe([(8, -38), (12, -28), (17, -8), (18, 0)]), Paint.cocoa)
            face(0, -47, radius: 7.5, in: context)
            context.paint(
                .blob([(-7, -46), (-8, -38), (0, -32), (8, -38), (7, -46), (0, -42)]), Paint.shade, outline: 1)
            context.paint(.oval(0, -53, 17, 4), Paint.crust, outline: 1)
        case .shepherd:
            context.tube(.curve([(17, 0), (17, -58), (13, -64), (9, -60)]), 3, darkWood, edge: 5.5)
            context.paint(lathe([(8, -38), (12, -28), (17, -8), (18, 0)]), Paint.wine)
            face(0, -47, radius: 7.5, in: context)
            context.paint(
                .blob([(-9, -50), (-8, -60), (0, -63), (8, -60), (9, -50), (0, -53)]), Paint.cocoa, outline: 1.1)
        case .crib:
            context.paint(.polygon([(-17, -16), (17, -16), (13, 0), (-13, 0)]), wood, outline: 1.3)
            context.paint(.oval(0, -16, 32, 8), Paint.gold, outline: 1.2)
            context.paint(.oval(1, -19, 20, 8), Paint.snow, outline: 1.1)
            context.ball(-7, -20, 4, Paint.skin, outline: 1)
            context.fill(.star(0, -36, outer: 6, inner: 2.4), with: .color(Paint.gold))
        case .sheep:
            for x: CGFloat in [-8, -3, 3, 8] { context.ink(.line([(x, -5), (x, 0)]), 3, Paint.ink) }
            context.paint(.blob([(-14, -9), (-11, -19), (0, -22), (11, -19), (14, -9), (0, -4)]), Paint.snow)
            context.paint(.oval(0, -8, 12, 11), Paint.ink.lighter(0.15), outline: 1)
            context.fill(.circle(-2.5, -9, 1.1), with: .color(.white))
            context.fill(.circle(2.5, -9, 1.1), with: .color(.white))
        case .angel:
            for side: CGFloat in [-1, 1] {
                context.paint(
                    .blob([(side * 4, -34), (side * 20, -48), (side * 22, -34), (side * 12, -26)]), Paint.gold,
                    outline: 1.2)
            }
            context.paint(lathe([(7, -36), (11, -26), (16, -8), (17, 0)]), Paint.snow)
            context.ink(.curve([(-15, -6), (0, -3), (15, -6)]), 2.2, Paint.gold)
            face(0, -44, radius: 7, in: context)
            context.paint(
                .blob([(-7, -45), (-6, -52), (0, -54), (6, -52), (7, -45), (0, -49)]), Paint.gold, outline: 1)
            context.ink(.oval(0, -58, 14, 4), 1.8, Paint.gold.lighter(0.2))
        }
    }

    private static func face(_ x: CGFloat, _ y: CGFloat, radius: CGFloat, in context: GraphicsContext) {
        context.ball(x, y, radius, Paint.skin, outline: 1.2)
        context.eyes(x, y - 0.5, apart: radius * 0.8, size: 1.2)
        context.fill(.circle(x - radius * 0.55, y + 2, 1.6), with: .color(Paint.blush.opacity(0.7)))
        context.fill(.circle(x + radius * 0.55, y + 2, 1.6), with: .color(Paint.blush.opacity(0.7)))
    }

    // MARK: Propeller

    private static func propeller(_ set: StageSet, in context: GraphicsContext) {
        let hub = CGPoint(x: 0, y: -propellerHeight)
        let turn = angle(set)
        let blur = speed(set) / topSpeed
        context.fill(
            .oval(hub.x, hub.y, bladeLength * 2, bladeLength * 2 * propellerTilt),
            with: .color(lightWood.opacity(0.28 * blur)))
        for isFront in [false, true] {
            if isFront { context.ball(hub.x, hub.y, 9, Paint.gold) }
            for blade in 0..<bladeCount {
                let phase = turn + Double(blade) / Double(bladeCount) * 2 * .pi
                guard (sin(phase) >= 0) == isFront else { continue }
                self.blade(phase, index: blade, hub: hub, in: context)
            }
        }
        context.ball(hub.x, hub.y - 14, 5, Paint.gold, outline: 1.2)
    }

    /// A vane seen from the side. It is pitched, so its width changes as it comes around.
    private static func blade(_ phase: Double, index: Int, hub: CGPoint, in context: GraphicsContext) {
        let tip = CGPoint(
            x: hub.x + bladeLength * CGFloat(cos(phase)), y: hub.y + bladeLength * propellerTilt * CGFloat(sin(phase)))
        let width = CGFloat(6 + 9 * (0.5 + 0.5 * cos(2 * phase + 0.8)))
        let lean: CGFloat = cos(phase) > 0 ? 4 : -4
        let light = 0.5 + 0.5 * sin(phase + 0.6)
        let base = index.isMultiple(of: 2) ? lightWood : Paint.cranberry
        context.paint(
            .polygon([
                (hub.x, hub.y - 3), (tip.x + lean, tip.y - width), (tip.x - lean, tip.y + width), (hub.x, hub.y + 3),
            ]), base.mix(with: .white, by: 0.22 * light).mix(with: .black, by: 0.2 * (1 - light)), outline: 1.3)
    }
}
