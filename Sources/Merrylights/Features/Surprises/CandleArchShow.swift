import MerryCore
import SwiftUI

/// Schwibbogen: an Erzgebirge candle arch rises along the bottom and its candles light in a slow wave.
enum CandleArchShow: SurpriseShow {
    static let stills = [(name: "candle-arch", time: 9.0), (name: "candle-arch-2", time: 4.8)]

    private static let rises = 2.4
    private static let waveStart = 2.8
    private static let candleGap = 0.45
    private static let candleFade = 1.2
    private static let fades = 11.4
    private static let sinks = 12.6
    /// Below the screen's edge, the height of the arch and some more.
    private static let hideDepth: CGFloat = 420

    private static let outerRadius: CGFloat = 325
    private static let innerRadius: CGFloat = 285
    private static let plank: CGFloat = 26
    private static let candleCount = 9
    private static let candleHeight: CGFloat = 40

    private static let darkWood = Color(hex: 0x4B2C1A)
    private static let plankWood = Color(hex: 0x7A4A2B)
    private static let lampLight = Color(hex: 0xFFD36E)
    private static let far = Color(hex: 0x2A1E34)
    private static let middle = Color(hex: 0x1A1120)
    private static let black = Color(hex: 0x0B0709)

    /// Points along the arch from its left foot to its right foot.
    private static func arc(_ radius: CGFloat, around center: CGPoint, steps: Int = 64) -> [(CGFloat, CGFloat)] {
        (0...steps).map { step in
            let angle = Double.pi * (1 + Double(step) / Double(steps))
            return (center.x + radius * CGFloat(cos(angle)), center.y + radius * CGFloat(sin(angle)))
        }
    }

    static func emblem(_ box: GraphicsContext) {
        let center = CGPoint(x: 32, y: 54)
        let inside = Path.polygon(arc(21, around: center, steps: 24))
        box.paint(.box(3, 53, 58, 7, round: 2), plankWood, outline: 1.2)
        box.paint(
            .polygon(arc(28, around: center, steps: 24) + arc(21, around: center, steps: 24).reversed()), darkWood)
        var scene = box
        scene.clip(to: inside)
        scene.fill(
            inside,
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x1C2552), Color(hex: 0xC2634A)]), startPoint: CGPoint(x: 32, y: 33),
                endPoint: CGPoint(x: 32, y: 54)))
        for (x, height) in [(17.0, 14.0), (47.0, 16.0), (22.0, 10.0)] {
            scene.fill(
                .polygon([(x - 4, 53), (x, 53 - height), (x + 4, 53)]), with: .color(black))
        }
        scene.fill(.box(27, 42, 9, 12), with: .color(black))
        scene.fill(.polygon([(26, 42), (31.5, 34), (37, 42)]), with: .color(black))
        scene.fill(.box(30, 46, 3, 4), with: .color(lampLight))
        scene.fill(.box(38, 46, 7, 7), with: .color(black))
        scene.fill(.box(40, 48, 3, 3), with: .color(lampLight))
        for step in 0..<5 {
            let angle = Double.pi * (1.18 + 0.64 * Double(step) / 4)
            let foot = CGPoint(x: 32 + 27 * cos(angle), y: 54 + 27 * sin(angle))
            box.paint(.box(foot.x - 1.6, foot.y - 8, 3.2, 8, round: 1), Paint.snow, outline: 0.9)
            box.fill(.oval(foot.x, foot.y - 11, 3.6, 5.5), with: .color(Paint.gold))
        }
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let rise = set.ease(0.2, rises)
        let sink = set.ease(sinks, set.duration - 0.2)
        var arch = context
        arch.translateBy(x: set.size.width / 2, y: set.ground + hideDepth * (1 - rise + sink))
        if set.isMirrored { arch.scaleBy(x: -1, y: 1) }
        frame(in: arch)
        scene(set, in: arch)
        candles(set, in: arch)
    }

    // MARK: Timing

    /// How lit a spot is that a fraction of the way along the arch from the left. The light runs in a wave from the left
    /// and goes out the same way.
    private static func light(at fraction: CGFloat, _ set: StageSet) -> Double {
        let start = waveStart + Double(fraction) * Double(candleCount - 1) * candleGap
        let out = fades + Double(fraction) * 0.4
        return set.ease(start, start + candleFade) * (1 - set.ease(out, out + 1.3))
    }

    private static func candleLight(_ candle: Int, _ set: StageSet) -> Double {
        light(at: CGFloat(candle) / CGFloat(candleCount - 1), set)
    }

    /// Where along the arch from the left a spot is, 0 to 1, for the wave to meet it.
    private static func fraction(of x: CGFloat) -> CGFloat { (x + innerRadius) / (innerRadius * 2) }

    // MARK: Wood

    private static func frame(in context: GraphicsContext) {
        let center = CGPoint(x: 0, y: -plank)
        let mid = (outerRadius + innerRadius) / 2
        context.paint(.box(-outerRadius - 18, -plank, outerRadius * 2 + 36, plank, round: 8), plankWood)
        context.ink(.line([(-outerRadius, -plank + 9), (outerRadius, -plank + 9)]), 2.4, Paint.gold.darker(0.2))
        context.gloss(.box(-outerRadius, -plank + 3, 220, 3, round: 1.5), 0.3)
        context.paint(
            .polygon(arc(outerRadius, around: center) + arc(innerRadius, around: center).reversed()), darkWood)
        context.ink(.line(arc(outerRadius - 5, around: center)), 2.4, plankWood)
        context.ink(.line(arc(innerRadius + 5, around: center)), 2.4, Paint.gold.darker(0.15))
        context.stroke(
            Path.line(arc(mid, around: center)), with: .color(Paint.amber),
            style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: [0.1, 17]))
    }

    private static func candlePosition(_ candle: Int) -> CGPoint {
        let angle = Double.pi * (1.14 + 0.72 * Double(candle) / Double(candleCount - 1))
        let radius = outerRadius - 6
        return CGPoint(x: radius * CGFloat(cos(angle)), y: -plank + radius * CGFloat(sin(angle)))
    }

    /// Electric candles. Their bulbs glow steadily, they never flicker.
    private static func candles(_ set: StageSet, in context: GraphicsContext) {
        for candle in 0..<candleCount {
            let foot = candlePosition(candle)
            let lit = candleLight(candle, set)
            var one = context
            one.translateBy(x: foot.x, y: foot.y)
            one.glow(at: CGPoint(x: 0, y: -candleHeight - 9), radius: 74, color: Paint.candleGlow, strength: lit * 0.9)
            one.paint(.box(-12, -4, 24, 9, round: 3), Paint.gold.darker(0.1), outline: 1.3)
            one.paint(.box(-5, -candleHeight, 10, candleHeight - 3, round: 3), Paint.snow, outline: 1.3)
            one.fill(.box(-5, -candleHeight * 0.6, 10, 4), with: .color(Paint.cranberry))
            let bulb = Path.blob([
                (0, -candleHeight - 20), (-5.5, -candleHeight - 9), (0, -candleHeight - 1), (5.5, -candleHeight - 9),
            ])
            one.fill(bulb, with: .color(Color(hex: 0x8B7B5A).mix(with: Color(hex: 0xFFC24A), by: lit)))
            one.ink(bulb, 1.3)
        }
    }

    // MARK: Scene

    private static func scene(_ set: StageSet, in context: GraphicsContext) {
        let inside = Path.polygon(arc(innerRadius, around: CGPoint(x: 0, y: -plank)))
        var scene = context
        scene.clip(to: inside)
        scene.fill(
            inside,
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x121C3A), Color(hex: 0x3B3566), Color(hex: 0x8A4F6A)]),
                startPoint: CGPoint(x: 0, y: -plank - innerRadius), endPoint: CGPoint(x: 0, y: -plank)))
        let glowing = (0..<candleCount).reduce(0) { $0 + candleLight($1, set) } / Double(candleCount)
        scene.fill(
            inside,
            with: .radialGradient(
                Gradient(colors: [Paint.candleGlow.opacity(0.6 * glowing), Paint.candleGlow.opacity(0)]),
                center: CGPoint(x: 0, y: -plank - 30),
                startRadius: 0, endRadius: 320))
        scene.translateBy(x: 0, y: -plank)
        sky(in: scene)
        let ground: CGFloat = -28
        scene.fill(
            .blob([
                (-290, 0), (-290, -96), (-205, -142), (-125, -104), (-45, -150), (45, -112), (135, -158), (215, -110),
                (290, -100), (290, 0),
            ]), with: .color(far))
        scene.fill(
            .blob([(-290, 0), (-290, -56), (-190, -74), (-80, -50), (40, -66), (150, -48), (290, -70), (290, 0)]),
            with: .color(middle))
        for (x, height) in [(-262.0, 96.0), (-178, 78), (84, 86), (136, 70), (252, 104)] {
            fir(x, ground, height, color: middle, in: scene)
        }
        house(-205, ground, width: 56, height: 38, roof: 26, windows: [-12, 12], set, in: scene)
        house(-148, ground, width: 40, height: 30, roof: 20, windows: [0], set, in: scene)
        house(164, ground, width: 50, height: 36, roof: 24, windows: [-10, 10], set, in: scene)
        house(224, ground, width: 44, height: 30, roof: 22, windows: [0], set, in: scene)
        church(-8, ground, set, in: scene)
        miner(-100, ground, facing: 1, set, in: scene)
        miner(106, ground, facing: -1, set, in: scene)
        for (x, height) in [(-236.0, 124.0), (-126, 90), (62, 112), (196, 92), (268, 78)] {
            fir(x, ground, height, color: black, in: scene)
        }
        scene.fill(
            .blob([
                (-290, 0), (-290, -34), (-150, -42), (-60, -32), (0, -36), (60, -32), (150, -42), (290, -34), (290, 0),
            ]),
            with: .color(black))
    }

    private static func sky(in context: GraphicsContext) {
        for index in 0..<16 {
            let x = (scatter(index, 4010) - 0.5) * 500
            let y = -(120 + scatter(index, 4011) * 150)
            context.fill(.circle(x, y, 0.9 + scatter(index, 4012) * 1.2), with: .color(.white.opacity(0.85)))
        }
        let moon = Path.circle(-150, -215, 17).subtracting(.circle(-143, -221, 15))
        context.fill(moon, with: .color(Color(hex: 0xFFF0C0)))
    }

    private static func fir(
        _ x: CGFloat, _ ground: CGFloat, _ height: CGFloat, color: Color, in context: GraphicsContext
    ) {
        context.fill(.box(x - 2.5, ground - height * 0.14, 5, height * 0.14), with: .color(color))
        for tier in 0..<3 {
            let base = ground - height * (0.1 + 0.27 * CGFloat(tier))
            let half = height * 0.21 * (1 - 0.24 * CGFloat(tier))
            context.fill(
                .polygon([(x - half, base), (x, base - height * 0.42), (x + half, base)]), with: .color(color))
        }
    }

    /// A window that lights up when the wave of light reaches it.
    private static func window(
        _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ set: StageSet, in context: GraphicsContext
    ) {
        let lit = light(at: fraction(of: x), set)
        let frame = Path.box(x - width / 2, y - height, width, height, round: width / 3)
        context.fill(frame, with: .color(lampLight.opacity(lit)))
        context.ink(.line([(x, y - height), (x, y)]), 1, black)
        context.ink(.line([(x - width / 2, y - height * 0.45), (x + width / 2, y - height * 0.45)]), 1, black)
        context.glow(at: CGPoint(x: x, y: y - height / 2), radius: 26, color: Paint.candleGlow, strength: lit * 0.55)
    }

    private static func house(
        _ x: CGFloat, _ ground: CGFloat, width: CGFloat, height: CGFloat, roof: CGFloat, windows: [CGFloat],
        _ set: StageSet, in context: GraphicsContext
    ) {
        context.fill(.box(x - width / 2, ground - height, width, height), with: .color(black))
        context.fill(
            .polygon([
                (x - width / 2 - 4, ground - height), (x, ground - height - roof), (x + width / 2 + 4, ground - height),
            ]),
            with: .color(black))
        context.fill(.box(x + width * 0.18, ground - height - roof * 0.9, 6, roof * 0.6), with: .color(black))
        for offset in windows { window(x + offset, ground - 8, 9, 13, set, in: context) }
    }

    private static func church(_ x: CGFloat, _ ground: CGFloat, _ set: StageSet, in context: GraphicsContext) {
        context.fill(.box(x - 66, ground - 46, 70, 46), with: .color(black))
        context.fill(
            .polygon([(x - 72, ground - 46), (x - 31, ground - 76), (x + 8, ground - 46)]), with: .color(black))
        context.fill(.box(x + 4, ground - 112, 34, 112), with: .color(black))
        context.fill(
            .polygon([(x + 1, ground - 112), (x + 21, ground - 186), (x + 41, ground - 112)]), with: .color(black))
        context.ink(.line([(x + 21, ground - 186), (x + 21, ground - 202)]), 2.2, black)
        context.ink(.line([(x + 15, ground - 195), (x + 27, ground - 195)]), 2.2, black)
        window(x + 21, ground - 84, 10, 20, set, in: context)
        window(x + 21, ground - 50, 8, 14, set, in: context)
        for offset in [-52.0, -30, -8] { window(x + offset, ground - 6, 8, 18, set, in: context) }
    }

    /// A miner in his Habit with a lamp in one hand and a pick over the other shoulder.
    private static func miner(
        _ x: CGFloat, _ ground: CGFloat, facing: CGFloat, _ set: StageSet, in context: GraphicsContext
    ) {
        var one = context
        one.translateBy(x: x, y: ground)
        one.scaleBy(x: facing, y: 1)
        one.fill(.box(-6.5, -22, 5.5, 22), with: .color(black))
        one.fill(.box(1, -22, 5.5, 22), with: .color(black))
        one.fill(.polygon([(-10, -22), (-7, -46), (7, -46), (10, -22)]), with: .color(black))
        one.fill(.circle(0, -53, 6.5), with: .color(black))
        one.fill(.oval(0, -57, 20, 4.5), with: .color(black))
        one.fill(.polygon([(-6, -57), (-5, -66), (5, -66), (6, -57)]), with: .color(black))
        one.ink(.line([(-4, -42), (-13, -62)]), 3.4, black)
        one.ink(.curve([(-21, -64), (-13, -72), (-4, -66)]), 3, black)
        one.ink(.line([(5, -42), (13, -34)]), 3.6, black)
        let lit = light(at: fraction(of: x + 13 * facing), set)
        one.fill(.box(10, -35, 7, 9, round: 2), with: .color(black.mix(with: lampLight, by: lit)))
        one.glow(at: CGPoint(x: 13.5, y: -30), radius: 34, color: Paint.candleGlow, strength: lit * 0.8)
    }
}
