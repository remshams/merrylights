import MerryCore
import SwiftUI

/// Paints every built-in charm in a 64 by 64 box. `isLit` is the bright state of a light or the second pose of a
/// character. Lights hang down from the middle of the top edge.
enum CharmArt {
    static let bulbColors: [Color] = [
        Color(hex: 0xFF2E3F), Color(hex: 0x21C45D), Color(hex: 0x2D8CFF), Color(hex: 0xFFB81F), Color(hex: 0xE24BFF),
    ]
    private static let baubleColors = [Paint.cranberry, Paint.gold, Color(hex: 0x2D6BD8), Paint.pine]
    /// The hottest part of a flame, and champagne and a clock face in its light.
    private static let paleGold = Color(hex: 0xFFF2B0)
    private static let cloverGreen = Color(hex: 0x35C46A)

    /// The light a charm gives off, or nil for charms that don't glow.
    static func glow(_ kind: CharmKind, variant: Int) -> Color? {
        switch kind {
        case .standardBulb: bulbColors[variant % bulbColors.count]
        case .fairyLight, .candle, .lantern: Color(hex: 0xFFC46B)
        case .icicle, .snowflake: Color(hex: 0x8FD0FF)
        case .star: Paint.gold
        case .chili: variant.isMultiple(of: 2) ? Color(hex: 0xFF4A30) : Paint.gold
        case .bauble: baubleColors[variant % baubleColors.count]
        case .tree, .champagne, .midnightClock: Color(hex: 0xFFE08A)
        case .reindeer: Color(hex: 0xFF3B3B)
        case .rocket: Paint.carrot
        default: nil
        }
    }

    /// Where the light sits in the box.
    static func glowCenter(_ kind: CharmKind) -> CGPoint {
        switch kind {
        case .fairyLight: CGPoint(x: 32, y: 22)
        case .candle: CGPoint(x: 32, y: 15)
        case .reindeer: CGPoint(x: 32, y: 45)
        case .tree: CGPoint(x: 32, y: 12)
        case .rocket: CGPoint(x: 32, y: 51)
        case .champagne: CGPoint(x: 32, y: 22)
        default: CGPoint(x: 32, y: 36)
        }
    }

    static func draw(_ kind: CharmKind, variant: Int, isLit: Bool, in context: GraphicsContext) {
        switch kind {
        case .standardBulb: bulb(bulbColors[variant % bulbColors.count], isLit, context)
        case .fairyLight: fairyLight(isLit, context)
        case .lantern: lantern(variant, isLit, context)
        case .icicle: icicle(isLit, context)
        case .snowflake: snowflake(isLit, context)
        case .star: star(isLit, context)
        case .holly: holly(isLit, context)
        case .bauble: bauble(baubleColors[variant % baubleColors.count], isLit, context)
        case .bell: bell(isLit, context)
        case .candyCane: candyCane(context)
        case .stocking: stocking([Paint.cranberry, Paint.pine, Color(hex: 0x2D6BD8), Paint.wine][variant % 4], context)
        case .present: present(variant, context)
        case .tree: tree(isLit, context)
        case .candle: candle(isLit, context)
        case .snowman: snowman(isLit, context)
        case .snowFamily: snowFamily(isLit, context)
        case .santa: santa(isLit, context)
        case .elf: elf(isLit, context)
        case .reindeer: reindeer(isLit, context)
        case .penguin: penguin(isLit, context)
        case .gingerbread: gingerbread(isLit, context)
        case .cocoa: cocoa(isLit, context)
        case .chili: chili(variant, isLit, context)
        case .smiley: smiley(variant, isLit, context)
        case .rocket: rocket(isLit, context)
        case .champagne: champagne(isLit, context)
        case .clover: clover(isLit, context)
        case .luckyPig: luckyPig(isLit, context)
        case .midnightClock: midnightClock(isLit, context)
        }
    }

    // MARK: Lights

    private static func socket(_ context: GraphicsContext, width: CGFloat = 15, bottom: CGFloat = 17) {
        context.paint(.box(32 - width / 2, 1, width, bottom - 1, round: 3), Paint.pine)
        for y in stride(from: 6, to: bottom - 2, by: 4) {
            context.ink(.line([(32 - width / 2 + 2, y), (32 + width / 2 - 2, y)]), 1, Paint.forest)
        }
    }

    private static func bulb(_ color: Color, _ isLit: Bool, _ context: GraphicsContext) {
        let glass = Path.blob([
            (26, 16), (19, 28), (20, 42), (27, 55), (32, 62), (37, 55), (44, 42), (45, 28), (38, 16),
        ])
        let colors =
            isLit
            ? [Color.white, color.lighter(0.35), color, color, color.darker(0.15)]
            : [color.darker(0.1), color.darker(0.38), color.darker(0.55)]
        context.fill(
            glass,
            with: .radialGradient(
                Gradient(colors: colors), center: CGPoint(x: 31, y: 34), startRadius: 0, endRadius: 30))
        context.ink(glass, 1.6, color.darker(0.65))
        context.gloss(.blob([(25, 24), (23, 32), (24, 40), (27, 36), (28, 27)]), isLit ? 0.85 : 0.35)
        socket(context)
    }

    private static func fairyLight(_ isLit: Bool, _ context: GraphicsContext) {
        context.paint(.box(29, 1, 6, 9, round: 2), Paint.forest, outline: 1)
        let drop = Path.blob([(29, 10), (25, 20), (28, 29), (32, 33), (36, 29), (39, 20), (35, 10)])
        let colors = isLit ? [Color.white, Paint.warm, Paint.gold] : [Color(hex: 0xC9A766), Color(hex: 0x8A6A36)]
        context.fill(
            drop,
            with: .radialGradient(
                Gradient(colors: colors), center: CGPoint(x: 32, y: 21), startRadius: 0, endRadius: 13))
        context.ink(drop, 1, Paint.crust)
    }

    private static func icicle(_ isLit: Bool, _ context: GraphicsContext) {
        let spikes: [(x: CGFloat, width: CGFloat, length: CGFloat)] = [(20, 12, 34), (44, 12, 40), (32, 16, 60)]
        for spike in spikes {
            let half = spike.width / 2
            let shape = Path.blob([
                (spike.x - half, 2), (spike.x - half * 0.7, spike.length * 0.45), (spike.x, spike.length),
                (spike.x + half * 0.7, spike.length * 0.45), (spike.x + half, 2),
            ])
            context.fill(
                shape,
                with: .linearGradient(
                    Gradient(
                        colors: isLit
                            ? [.white, Paint.ice, Color(hex: 0x9AD4FF)]
                            : [Paint.ice, Paint.frost, Color(hex: 0x5C93C4)]),
                    startPoint: CGPoint(x: spike.x - half, y: 0), endPoint: CGPoint(x: spike.x + half, y: spike.length))
            )
            context.ink(shape, 1.2, Color(hex: 0x4C7FAE))
            context.ink(
                .line([(spike.x - half * 0.35, 6), (spike.x - half * 0.2, spike.length * 0.55)]), 1.6,
                .white.opacity(0.9))
        }
        context.fill(.blob([(12, 1), (14, 8), (24, 5), (32, 9), (41, 5), (50, 8), (52, 1)]), with: .color(Paint.snow))
    }

    private static func chili(_ variant: Int, _ isLit: Bool, _ context: GraphicsContext) {
        let color = variant.isMultiple(of: 2) ? Color(hex: 0xE8261C) : Color(hex: 0xFFC21A)
        let pod = Path.blob([(24, 13), (20, 24), (22, 38), (32, 52), (46, 61), (40, 48), (41, 34), (42, 22), (38, 12)])
        context.paint(pod, isLit ? color.lighter(0.12) : color.darker(0.3))
        context.gloss(.blob([(26, 20), (25, 30), (29, 40), (30, 30), (30, 20)]), isLit ? 0.7 : 0.3)
        context.paint(.blob([(22, 15), (25, 9), (32, 7), (39, 9), (42, 15), (36, 17), (32, 14), (27, 17)]), Paint.pine)
        context.ink(.curve([(32, 8), (31, 4), (34, 1)]), 3, Paint.forest)
    }

    private static func lantern(_ variant: Int, _ isLit: Bool, _ context: GraphicsContext) {
        let color = variant.isMultiple(of: 2) ? Paint.cranberry : Paint.iron
        context.ink(.curve([(24, 14), (25, 4), (32, 1), (39, 4), (40, 14)]), 2)
        context.paint(.polygon([(18, 20), (25, 12), (39, 12), (46, 20)]), color)
        let window = Path.box(20, 20, 24, 32, round: 2)
        context.fill(
            window,
            with: .radialGradient(
                Gradient(
                    colors: isLit ? [.white, Paint.warm, Paint.amber] : [Color(hex: 0x6B5535), Color(hex: 0x33281C)]),
                center: CGPoint(x: 32, y: 38), startRadius: 0, endRadius: 22))
        context.paint(.box(28, 40, 8, 12, round: 1), Paint.snow, outline: 1)
        if isLit { flame(32, 35, 1, context) }
        context.ink(window, 2)
        context.ink(.line([(26, 20), (26, 52)]), 1.2)
        context.ink(.line([(38, 20), (38, 52)]), 1.2)
        context.paint(.box(16, 52, 32, 7, round: 2), color)
    }

    private static func flame(_ x: CGFloat, _ y: CGFloat, _ scale: CGFloat, _ context: GraphicsContext) {
        context.fill(
            .blob([(x, y - 8 * scale), (x - 4 * scale, y), (x, y + 5 * scale), (x + 4 * scale, y)]),
            with: .color(Paint.carrot))
        context.fill(
            .blob([(x, y - 4 * scale), (x - 2 * scale, y + 1), (x, y + 4 * scale), (x + 2 * scale, y + 1)]),
            with: .color(paleGold))
    }

    private static func candle(_ isLit: Bool, _ context: GraphicsContext) {
        context.paint(.oval(32, 58, 34, 9), Paint.gold)
        context.paint(.box(24, 25, 16, 32, round: 3), Paint.cranberry)
        context.paint(
            .blob([(23, 27), (25, 35), (28, 30), (31, 39), (35, 30), (38, 34), (41, 27), (32, 23)]), Paint.snow,
            outline: 1)
        context.ink(.line([(32, 24), (32, 19)]), 1.6)
        if isLit {
            flame(32, 14, 1.35, context)
        } else {
            context.fill(.circle(32, 18, 1.6), with: .color(Paint.carrot))
        }
        for (x, y) in [(21.0, 55.0), (43, 55)] { leaf(x, y, x < 32 ? 2.7 : 0.4, 17, context) }
        for x in [28.0, 33, 37] { context.ball(x, 56, 3, Paint.cranberry, outline: 1) }
    }

    // MARK: Ornaments

    private static func leaf(_ x: CGFloat, _ y: CGFloat, _ angle: Double, _ length: CGFloat, _ context: GraphicsContext)
    {
        var leaf = context
        leaf.translateBy(x: x, y: y)
        leaf.rotate(by: .radians(angle))
        let unit = length / 10
        let shape = Path { path in
            path.move(to: CGPoint(x: -5 * unit, y: 0))
            for side in [-1.0, 1.0] {
                let tips: [(Double, Double)] = [(-3, 2.6), (0, 3.2), (3, 2.4)]
                let ordered = side < 0 ? tips : tips.reversed()
                var last = side < 0 ? -5.0 : 5.0
                for (tip, height) in ordered {
                    path.addQuadCurve(
                        to: CGPoint(x: tip * unit, y: side * height * unit),
                        control: CGPoint(x: (last + tip) / 2 * unit, y: side * 0.9 * unit))
                    last = tip
                }
                path.addQuadCurve(
                    to: CGPoint(x: -side * 5 * unit, y: 0),
                    control: CGPoint(x: (last - side * 5) / 2 * unit, y: side * 0.7 * unit))
            }
            path.closeSubpath()
        }
        leaf.paint(shape, Paint.pine, outline: 1.3)
        leaf.ink(.line([(-4 * unit, 0), (4 * unit, 0)]), 0.9, Color(hex: 0x7FD6A0))
    }

    private static func holly(_ isLit: Bool, _ context: GraphicsContext) {
        leaf(19, 37, 2.6, 34, context)
        leaf(45, 37, 0.54, 34, context)
        leaf(32, 46, 1.57, 30, context)
        let berry = isLit ? Color(hex: 0xFF3B4E) : Paint.cranberry
        for (x, y) in [(25.0, 23.0), (39, 23), (32, 31)] { context.ball(x, y, 7, berry) }
    }

    private static func hook(_ y: CGFloat, _ context: GraphicsContext) {
        context.ink(.circle(32, y - 5, 3), 1.6, Paint.crust)
        context.paint(.box(27, y - 2, 10, 7, round: 1.5), Paint.gold, outline: 1.2)
    }

    private static func bauble(_ color: Color, _ isLit: Bool, _ context: GraphicsContext) {
        hook(8, context)
        context.ball(32, 36, 24, isLit ? color.lighter(0.15) : color)
        var band = context
        band.clip(to: .circle(32, 36, 23))
        band.fill(.box(6, 31, 52, 11), with: .color(.white.opacity(0.9)))
        for x in stride(from: 10, through: 58, by: 8.0) {
            band.fill(.star(x, 36.5, outer: 4, inner: 1.8), with: .color(color.darker(0.1)))
        }
        context.gloss(.blob([(16, 26), (21, 18), (29, 15), (26, 21), (20, 28)]), isLit ? 0.95 : 0.6)
    }

    private static func bell(_ isLit: Bool, _ context: GraphicsContext) {
        var bell = context
        bell.translateBy(x: 32, y: 8)
        bell.rotate(by: .degrees(isLit ? 14 : -14))
        bell.translateBy(x: -32, y: -8)
        bell.ball(isLit ? 27 : 37, 55, 6, Paint.amber)
        bell.paint(.blob([(32, 10), (22, 15), (18, 32), (12, 50), (32, 53), (52, 50), (46, 32), (42, 15)]), Paint.gold)
        bell.paint(.box(9, 47, 46, 7, round: 3.5), Paint.amber)
        bell.gloss(.blob([(25, 19), (22, 30), (19, 42), (25, 40), (28, 26)]), 0.6)
        leaf(22, 10, 2.8, 20, context)
        leaf(42, 10, 0.35, 20, context)
        context.ball(32, 10, 5, Paint.cranberry, outline: 1.2)
    }

    private static func candyCane(_ context: GraphicsContext) {
        let spine = Path { path in
            path.move(to: CGPoint(x: 40, y: 58))
            path.addLine(to: CGPoint(x: 40, y: 21))
            path.addArc(
                center: CGPoint(x: 28, y: 21), radius: 12, startAngle: .degrees(0), endAngle: .degrees(180),
                clockwise: true)
            path.addLine(to: CGPoint(x: 16, y: 27))
        }
        context.tube(spine, 11, Paint.snow, edge: 14)
        var stripes = context
        stripes.clip(to: spine.strokedPath(StrokeStyle(lineWidth: 11, lineCap: .round)))
        for y in stride(from: -6, through: 70, by: 11.0) {
            stripes.ink(.line([(6, y + 8), (54, y - 8)]), 4.6, Paint.cranberry)
        }
        context.ink(.line([(37, 54), (37, 24)]), 1.8, .white.opacity(0.75))
        context.paint(.blob([(40, 42), (28, 35), (26, 47)]), Paint.pine, outline: 1.2)
        context.paint(.blob([(40, 42), (52, 35), (54, 47)]), Paint.pine, outline: 1.2)
        context.ball(40, 42, 3.6, Paint.gold, outline: 1.2)
    }

    private static func stocking(_ color: Color, _ context: GraphicsContext) {
        context.ink(.curve([(40, 8), (46, 1), (48, 9)]), 1.8)
        context.paint(
            .blob([(22, 14), (23, 30), (20, 40), (10, 48), (12, 59), (25, 61), (42, 54), (45, 40), (45, 14)]), color)
        context.paint(.blob([(10, 49), (12, 59), (22, 61), (22, 50), (16, 46)]), Paint.snow, outline: 1.2)
        context.paint(.blob([(45, 40), (36, 42), (35, 52), (42, 54)]), Paint.snow, outline: 1.2)
        context.paint(.box(17, 6, 32, 13, round: 6), Paint.snow)
        context.fill(.star(34, 30, outer: 6, inner: 2.6), with: .color(Paint.gold))
    }

    private static func present(_ variant: Int, _ context: GraphicsContext) {
        let wraps: [(Color, Color)] = [
            (Paint.cranberry, Paint.gold), (Paint.pine, Paint.cranberry), (Color(hex: 0x2D6BD8), Paint.snow),
            (Paint.gold, Paint.cranberry),
        ]
        let (paper, ribbon) = wraps[variant % wraps.count]
        context.paint(.box(11, 29, 42, 33, round: 2), paper)
        for (x, y) in [(17.0, 40.0), (46, 46), (20, 54), (45, 35)] {
            context.fill(.circle(x, y, 1.8), with: .color(.white.opacity(0.7)))
        }
        context.paint(.box(28, 29, 8, 33), ribbon, outline: 1)
        context.paint(.box(8, 20, 48, 11, round: 2), paper.lighter(0.08))
        context.paint(.box(28, 20, 8, 11), ribbon, outline: 1)
        context.paint(.blob([(32, 20), (21, 21), (14, 13), (19, 6), (27, 10)]), ribbon)
        context.paint(.blob([(32, 20), (43, 21), (50, 13), (45, 6), (37, 10)]), ribbon)
        context.ball(32, 17, 4.4, ribbon, outline: 1.2)
    }

    private static func snowflake(_ isLit: Bool, _ context: GraphicsContext) {
        var arms = Path()
        for index in 0..<6 {
            let angle = Double(index) * .pi / 3
            func point(_ radius: Double, _ offset: Double = 0) -> CGPoint {
                CGPoint(x: 32 + cos(angle + offset) * radius, y: 33 + sin(angle + offset) * radius)
            }
            arms.move(to: CGPoint(x: 32, y: 33))
            arms.addLine(to: point(27))
            for (from, to) in [(12.0, 19.0), (19, 25)] {
                arms.move(to: point(to, 0.3))
                arms.addLine(to: point(from))
                arms.addLine(to: point(to, -0.3))
            }
        }
        context.ink(arms, 6.5, Color(hex: 0x3F7CB5))
        context.ink(arms, 3.6, isLit ? .white : Paint.ice)
        context.ball(32, 33, 5, isLit ? .white : Paint.ice, outline: 1.2)
    }

    private static func star(_ isLit: Bool, _ context: GraphicsContext) {
        let shape = Path.star(32, 34, outer: 29, inner: 13)
        context.ink(shape, 5)
        context.fill(
            shape,
            with: .radialGradient(
                Gradient(colors: isLit ? [.white, Color(hex: 0xFFE27A), Paint.gold] : [Paint.gold, Paint.amber]),
                center: CGPoint(x: 29, y: 28), startRadius: 0, endRadius: 30))
        for index in 0..<5 {
            let angle = Double(index) * 2 * .pi / 5 - .pi / 2
            context.ink(.line([(32, 34), (32 + cos(angle) * 26, 34 + sin(angle) * 26)]), 1, Paint.amber.darker(0.1))
        }
        context.eyes(32, 32, apart: 10, size: 2, closedLeft: isLit, closedRight: isLit)
        context.smile(32, 37, width: 8, depth: 3)
    }

    private static func tree(_ isLit: Bool, _ context: GraphicsContext) {
        context.paint(.box(27, 52, 10, 11), Paint.crust)
        for (top, width, bottom) in [(30.0, 50.0, 55.0), (19, 40, 42), (9, 29, 28)] {
            context.paint(
                .blob([
                    (32, top), (32 - width / 4, (top + bottom) / 2), (32 - width / 2, bottom), (32, bottom + 2),
                    (32 + width / 2, bottom), (32 + width / 4, (top + bottom) / 2),
                ]),
                Paint.pine)
            context.ink(
                .curve([(32 - width / 2 + 3, bottom - 1), (32, bottom + 1), (32 + width / 2 - 3, bottom - 1)]), 2,
                Paint.snow)
        }
        let dots: [(CGFloat, CGFloat)] = [
            (27, 23), (37, 25), (22, 37), (33, 36), (43, 38), (18, 50), (29, 48), (40, 50), (47, 51),
        ]
        for (index, dot) in dots.enumerated() {
            let isOn = index.isMultiple(of: 2) == isLit
            let color = bulbColors[index % bulbColors.count]
            context.ball(dot.0, dot.1, 2.6, isOn ? color.lighter(0.3) : color.darker(0.4), outline: 0.8)
        }
        context.paint(.star(32, 8, outer: 8, inner: 3.6), isLit ? Color(hex: 0xFFE27A) : Paint.gold, outline: 1.2)
    }

    private static func cocoa(_ isLit: Bool, _ context: GraphicsContext) {
        let drift: CGFloat = isLit ? 3 : -3
        for x in [24.0, 34] {
            context.ink(.curve([(x, 20), (x + drift, 14), (x - drift, 8), (x + drift, 2)]), 2.4, .white.opacity(0.8))
        }
        context.tube(.curve([(46, 32), (57, 32), (57, 47), (45, 48)]), 3.5, Paint.cranberry, edge: 6.5)
        context.paint(.blob([(11, 26), (12, 44), (17, 58), (30, 61), (42, 58), (47, 44), (48, 26)]), Paint.cranberry)
        context.paint(.oval(29.5, 26, 37, 11), Paint.cocoa)
        for (x, y) in [(21.0, 24.0), (30, 26), (38, 23)] {
            context.paint(.box(x - 4, y - 4, 8, 7, round: 2), Paint.snow, outline: 1)
        }
        context.fill(.star(29, 44, outer: 8, inner: 3.6, points: 6), with: .color(Paint.snow))
    }

    // MARK: Characters

    private static func santaHat(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, tip: CGFloat, _ context: GraphicsContext)
    {
        let half = width / 2
        context.paint(
            .blob([
                (x - half + 2, y), (x - half * 0.6, y - width * 0.42), (x, y - width * 0.6),
                (x + tip * 0.7, y - width * 0.5), (x + tip, y - width * 0.18), (x + half * 0.6, y - width * 0.25),
                (x + half - 2, y),
            ]),
            Paint.cranberry)
        context.paint(.box(x - half - 1, y - 4, width + 2, 8, round: 4), Paint.snow, outline: 1.3)
        context.ball(x + tip, y - width * 0.14, width * 0.12, Paint.snow, outline: 1.2)
    }

    private static func snowman(_ isLit: Bool, _ context: GraphicsContext) {
        let wave: CGFloat = isLit ? 14 : 30
        context.ink(.line([(17, 40), (5, 33)]), 2.4, Paint.crust)
        context.ink(.line([(8, 35), (4, 37)]), 1.8, Paint.crust)
        context.ink(.line([(46, 40), (58, wave)]), 2.4, Paint.crust)
        context.ink(.line([(56, wave + 4), (61, wave + 5)]), 1.8, Paint.crust)
        context.ball(32, 48, 15.5, Paint.snow)
        context.ball(32, 26, 11.5, Paint.snow)
        context.paint(.box(21, 15, 22, 4, round: 2), Paint.iron)
        context.paint(.box(25, 2, 14, 14, round: 2), Paint.iron)
        context.fill(.box(25.5, 11, 13, 3.4), with: .color(Paint.cranberry))
        context.eyes(32, 24, apart: 9, size: 1.7, closedLeft: isLit, closedRight: isLit)
        context.paint(.polygon([(31, 26), (42, 29), (31, 30)]), Paint.carrot, outline: 1)
        context.smile(31, 32, width: 9, depth: 2.4)
        context.paint(.box(22, 35, 20, 5, round: 2.5), Paint.pine, outline: 1.2)
        context.paint(.box(36, 38, 5, 12, round: 2), Paint.pine, outline: 1.2)
        for y in [47.0, 54] { context.fill(.circle(30, y, 1.8), with: .color(Paint.ink)) }
    }

    private static func snowFamily(_ isLit: Bool, _ context: GraphicsContext) {
        func person(_ x: CGFloat, _ ground: CGFloat, _ scale: CGFloat, _ scarf: Color, lean: CGFloat) {
            context.ball(x, ground - 9 * scale, 10 * scale, Paint.snow)
            context.ball(x + lean, ground - 24 * scale, 7.5 * scale, Paint.snow)
            context.paint(
                .box(x + lean - 6 * scale, ground - 19 * scale, 12 * scale, 3.4 * scale, round: 1.5), scarf, outline: 1)
            context.eyes(x + lean, ground - 25.5 * scale, apart: 5.5 * scale, size: 1.2 * scale)
            context.fill(.circle(x + lean, ground - 22.8 * scale, 1.4 * scale), with: .color(Paint.carrot))
        }
        let lean: CGFloat = isLit ? 2 : -1
        person(19, 62, 1.35, Paint.cranberry, lean: lean)
        person(46, 62, 1.1, Paint.pine, lean: -lean)
        person(33, 63, 0.7, Paint.gold, lean: 0)
        context.paint(.box(12 + lean, 14, 14, 3, round: 1), Paint.iron, outline: 1)
        context.paint(.box(15 + lean, 6, 8, 9, round: 1), Paint.iron, outline: 1)
    }

    private static func santa(_ isLit: Bool, _ context: GraphicsContext) {
        context.paint(.blob([(12, 30), (10, 44), (18, 57), (32, 63), (46, 57), (54, 44), (52, 30)]), Paint.snow)
        context.paint(.oval(32, 33, 30, 24), Paint.skin, outline: 0)
        context.paint(
            .blob([(16, 38), (24, 37), (32, 41), (40, 37), (48, 38), (46, 50), (32, 57), (18, 50)]), Paint.snow,
            outline: 0)
        context.eyes(32, 31, apart: 13, size: 2.1, closedRight: isLit)
        context.fill(.circle(21, 37, 3.4), with: .color(Paint.blush.opacity(0.8)))
        context.fill(.circle(43, 37, 3.4), with: .color(Paint.blush.opacity(0.8)))
        context.fill(.oval(32, 46, 8, 5), with: .color(Paint.wine))
        context.paint(.blob([(32, 40), (22, 39), (17, 44), (26, 45)]), Paint.snow, outline: 1.2)
        context.paint(.blob([(32, 40), (42, 39), (47, 44), (38, 45)]), Paint.snow, outline: 1.2)
        context.ball(32, 37.5, 3.6, Paint.blush, outline: 1.1)
        santaHat(32, 23, 40, tip: 25, context)
    }

    private static func elf(_ isLit: Bool, _ context: GraphicsContext) {
        context.paint(.polygon([(16, 34), (2, 27), (15, 42)]), Paint.skin)
        context.paint(.polygon([(48, 34), (62, 27), (49, 42)]), Paint.skin)
        context.paint(.oval(32, 38, 35, 33), Paint.skin)
        context.eyes(32, 36, apart: 14, size: 2.3, closedLeft: isLit, closedRight: isLit)
        for x in [20.0, 44] { context.fill(.circle(x, 43, 3.2), with: .color(Paint.blush.opacity(0.75))) }
        context.ink(.curve([(30, 39), (32, 42), (34, 39)]), 1.4)
        context.smile(32, 45, width: 12, depth: 4)
        context.paint(
            .blob([(14, 29), (20, 14), (30, 6), (44, 3), (40, 12), (48, 22), (50, 29), (32, 25)]), Paint.pine)
        context.paint(
            .blob([(12, 31), (17, 25), (24, 29), (32, 24), (40, 29), (47, 25), (52, 31), (32, 31)]), Paint.cranberry,
            outline: 1.2)
        context.ball(45, 4, 3.6, Paint.gold, outline: 1.2)
        context.paint(
            .polygon([(16, 63), (20, 55), (26, 60), (32, 54), (38, 60), (44, 55), (48, 63)]), Paint.cranberry,
            outline: 1.2)
    }

    private static func reindeer(_ isLit: Bool, _ context: GraphicsContext) {
        for side in [-1.0, 1.0] {
            func x(_ offset: CGFloat) -> CGFloat { 32 + side * offset }
            let antler = Path { path in
                path.addPath(.curve([(x(8), 20), (x(13), 12), (x(22), 2)]))
                path.addPath(.curve([(x(13), 12), (x(11), 6), (x(12), 2)]))
                path.addPath(.curve([(x(17), 8), (x(24), 10), (x(28), 7)]))
            }
            context.tube(antler, 2.8, Color(hex: 0xD9A066), edge: 5)
            let drop: CGFloat = isLit ? 0 : 3
            context.paint(.blob([(x(14), 25), (x(26), 19 + drop), (x(28), 25 + drop), (x(17), 32)]), Paint.fur)
        }
        context.paint(
            .blob([(18, 24), (19, 38), (21, 52), (32, 60), (43, 52), (45, 38), (46, 24), (32, 17)]), Paint.fur)
        context.paint(.oval(32, 48, 23, 22), Color(hex: 0xE3BC8E), outline: 0)
        context.eyes(32, 32, apart: 14, size: 2.6, closedLeft: isLit, closedRight: isLit)
        context.ball(32, 45, 6, isLit ? Color(hex: 0xFF3434) : Paint.cranberry)
        context.smile(32, 53, width: 9, depth: 2.6)
        context.paint(.box(20, 58, 24, 5, round: 2.5), Paint.cranberry, outline: 1.2)
        context.ball(32, 61, 3, Paint.gold, outline: 1)
    }

    private static func penguin(_ isLit: Bool, _ context: GraphicsContext) {
        let lift: CGFloat = isLit ? 9 : 0
        context.paint(.blob([(16, 34), (6 - lift / 4, 46 - lift * 1.8), (12, 48 - lift), (19, 44)]), Paint.iron)
        context.paint(.blob([(48, 34), (58 + lift / 4, 46 - lift * 1.8), (52, 48 - lift), (45, 44)]), Paint.iron)
        context.paint(
            .blob([(32, 11), (19, 18), (14, 38), (18, 57), (32, 61), (46, 57), (50, 38), (45, 18)]), Paint.iron)
        context.paint(
            .blob([(32, 23), (23, 19), (21, 29), (20, 46), (32, 57), (44, 46), (43, 29), (41, 19)]), Paint.snow,
            outline: 0)
        context.eyes(32, 26, apart: 10, size: 1.9)
        context.paint(.polygon([(27, 30), (37, 30), (32, 36)]), Paint.carrot, outline: 1.1)
        context.paint(.oval(23, 61, 13, 5), Paint.carrot, outline: 1.1)
        context.paint(.oval(41, 61, 13, 5), Paint.carrot, outline: 1.1)
        context.paint(.box(18, 37, 28, 5.5, round: 2.7), Paint.cranberry, outline: 1.2)
        context.paint(.box(37, 40, 6, 12, round: 2), Paint.cranberry, outline: 1.2)
        context.paint(.blob([(19, 16), (22, 6), (32, 2), (42, 6), (45, 16), (32, 13)]), Paint.pine)
        context.ball(32, 3, 3.8, Paint.snow, outline: 1.2)
    }

    private static func gingerbread(_ isLit: Bool, _ context: GraphicsContext) {
        let arm: CGFloat = isLit ? -7 : 3
        let body = Path { path in
            path.addPath(.circle(32, 18, 14))
            path.addPath(.box(21, 27, 22, 24, round: 9))
        }
        let limbs = Path { path in
            path.addPath(.line([(26, 35), (10, 35 + arm)]))
            path.addPath(.line([(38, 35), (54, 35 + arm)]))
            path.addPath(.line([(27, 47), (21, 58)]))
            path.addPath(.line([(37, 47), (43, 58)]))
        }
        context.ink(body, 3)
        context.tube(limbs, 11, Paint.cookie, edge: 14)
        context.fill(
            body,
            with: .linearGradient(
                Gradient(colors: [Paint.cookie.lighter(0.18), Paint.cookie]), startPoint: CGPoint(x: 20, y: 5),
                endPoint: CGPoint(x: 44, y: 52)))
        context.ink(.curve([(7, 39 + arm), (10, 36 + arm), (13, 39 + arm)]), 1.8, Paint.snow)
        context.ink(.curve([(51, 39 + arm), (54, 36 + arm), (57, 39 + arm)]), 1.8, Paint.snow)
        context.ink(.curve([(16, 57), (20, 54), (24, 57)]), 1.8, Paint.snow)
        context.ink(.curve([(40, 57), (44, 54), (48, 57)]), 1.8, Paint.snow)
        context.eyes(32, 16, apart: 11, size: 2)
        context.smile(32, 21, width: 12, depth: 4.5, line: 1.8)
        for x in [22.5, 41.5] { context.fill(.circle(x, 21, 2.2), with: .color(Paint.blush)) }
        for (y, color) in [(34.0, Paint.cranberry), (42, Paint.pine)] { context.ball(32, y, 2.7, color, outline: 1) }
    }

    private static func smiley(_ variant: Int, _ isLit: Bool, _ context: GraphicsContext) {
        context.ball(32, 37, 24, variant.isMultiple(of: 2) ? Color(hex: 0xFFD93B) : Color(hex: 0x8EDB4F))
        context.eyes(32, 34, apart: 17, size: 3, closedRight: isLit)
        if isLit {
            context.paint(
                .blob([(19, 42), (32, 45), (45, 42), (40, 52), (32, 55), (24, 52)]), Paint.wine, outline: 1.4)
            context.fill(.oval(32, 52, 11, 5), with: .color(Paint.blush))
        } else {
            context.smile(32, 43, width: 23, depth: 8, line: 2.2)
        }
        santaHat(32, 20, 36, tip: 24, context)
    }

    // MARK: New Year

    private static func rocket(_ isLit: Bool, _ context: GraphicsContext) {
        context.tube(.line([(32, 40), (32, 61)]), 2.4, Paint.cookie, edge: 5)
        // The fuse shows in both states, because the lit rocket fades in over the dark one.
        context.ink(.curve([(37, 43), (39, 49), (44, 48), (46, 53)]), 1.8, Paint.crust)
        if isLit {
            for (x, y) in [(19.0, 55.0), (45, 54), (24, 62), (41, 62)] {
                context.fill(.star(x, y, outer: 4, inner: 1.5, points: 4), with: .color(Paint.gold))
            }
            context.paint(
                .blob([(25, 43), (22, 50), (27, 54), (32, 63), (37, 54), (42, 50), (39, 43)]), Paint.carrot,
                outline: 1.2)
            context.fill(.blob([(28, 43), (27, 49), (32, 57), (37, 49), (36, 43)]), with: .color(paleGold))
        }
        let tube = Path.box(21, 18, 22, 27, round: 2)
        context.paint(tube, Color(hex: 0x2D6BD8), outline: 0)
        var stripes = context
        stripes.clip(to: tube)
        for y in [24.0, 45] { stripes.ink(.line([(16, y + 5), (48, y - 5)]), 5, Paint.snow) }
        context.ink(tube)
        context.paint(.star(32, 33, outer: 8, inner: 3.6), Paint.gold, outline: 1.2)
        context.paint(.polygon([(15, 21), (32, 2), (49, 21)]), Paint.cranberry)
        context.gloss(.polygon([(23, 17), (31, 7), (28, 17)]), 0.45)
    }

    private static func champagne(_ isLit: Bool, _ context: GraphicsContext) {
        context.paint(.oval(32, 59, 27, 7), Paint.ice)
        context.paint(.box(30, 43, 4, 15, round: 1.5), Paint.ice, outline: 1.2)
        let glass = Path { path in
            path.move(to: CGPoint(x: 22, y: 8))
            path.addCurve(
                to: CGPoint(x: 32, y: 46), control1: CGPoint(x: 20, y: 32), control2: CGPoint(x: 24, y: 45))
            path.addCurve(
                to: CGPoint(x: 42, y: 8), control1: CGPoint(x: 40, y: 45), control2: CGPoint(x: 44, y: 32))
            path.closeSubpath()
        }
        context.fill(glass, with: .color(Paint.ice.opacity(0.55)))
        var wine = context
        wine.clip(to: glass)
        wine.fill(
            .box(16, 15, 32, 32),
            with: .linearGradient(
                Gradient(
                    colors: isLit ? [paleGold, Paint.gold] : [Color(hex: 0xE8BE62), Color(hex: 0xB98432)]),
                startPoint: CGPoint(x: 32, y: 15), endPoint: CGPoint(x: 32, y: 46)))
        wine.fill(.box(16, 13, 32, 4), with: .color(Paint.snow))
        for (x, y, radius) in [(29.0, 38.0, 1.5), (35, 32, 1.8), (28, 26, 2), (36, 22, 1.5)] {
            context.fill(.circle(x, y, radius), with: .color(.white.opacity(isLit ? 1 : 0.6)))
        }
        context.ink(glass, 1.8)
        context.gloss(.blob([(25, 11), (25, 23), (28, 34), (28, 23), (27, 11)]), isLit ? 0.7 : 0.4)
        guard isLit else { return }
        for (x, y, radius) in [(26.0, 4.0, 2.4), (37, 3, 2), (33, 9, 1.8)] {
            context.ball(x, y, radius, Paint.warm, outline: 0.8)
        }
        for (x, y) in [(13.0, 17.0), (51, 13)] {
            context.fill(.star(x, y, outer: 6, inner: 1.8, points: 4), with: .color(Paint.warm))
        }
    }

    /// Four heart-shaped leaves around a point. `reach` is how far each one goes.
    private static func cloverLeaves(
        _ x: CGFloat, _ y: CGFloat, reach: CGFloat, _ color: Color, outline: CGFloat, _ context: GraphicsContext
    ) {
        for quarter in 0..<4 {
            var leaf = context
            leaf.translateBy(x: x, y: y)
            leaf.rotate(by: .degrees(45 + 90 * Double(quarter)))
            let heart = Path { path in
                path.move(to: .zero)
                path.addCurve(
                    to: CGPoint(x: 0, y: -reach * 0.8), control1: CGPoint(x: -reach * 0.85, y: -reach * 0.5),
                    control2: CGPoint(x: -reach * 0.5, y: -reach * 1.25))
                path.addCurve(
                    to: .zero, control1: CGPoint(x: reach * 0.5, y: -reach * 1.25),
                    control2: CGPoint(x: reach * 0.85, y: -reach * 0.5))
                path.closeSubpath()
            }
            leaf.paint(heart, color, outline: outline)
            leaf.ink(.line([(0, -reach * 0.15), (0, -reach * 0.6)]), outline * 0.7, color.lighter(0.5))
        }
    }

    private static func clover(_ isLit: Bool, _ context: GraphicsContext) {
        context.tube(.curve([(32, 30), (34, 46), (42, 60)]), 3.2, Paint.pine, edge: 6)
        cloverLeaves(32, 28, reach: 28, isLit ? cloverGreen : Paint.pine, outline: 1.5, context)
        guard isLit else { return }
        for (x, y, size) in [(21.0, 14.0, 6.0), (46, 36, 5)] {
            context.fill(.star(x, y, outer: size, inner: size * 0.3, points: 4), with: .color(.white))
        }
    }

    private static func luckyPig(_ isLit: Bool, _ context: GraphicsContext) {
        let pink = Color(hex: 0xF7A6B4)
        let hoof = Color(hex: 0xB9566B)
        for x in [22.0, 42] { context.paint(.oval(x, 59, 13, 8), hoof) }
        context.paint(.blob([(32, 32), (18, 38), (15, 51), (22, 60), (42, 60), (49, 51), (46, 38)]), pink)
        context.fill(.oval(32, 51, 20, 16), with: .color(pink.lighter(0.4)))
        for side in [-1.0, 1.0] {
            context.paint(
                .blob([(32 + side * 8, 12), (32 + side * 19, 3), (32 + side * 21, 14), (32 + side * 16, 21)]), hoof)
        }
        context.paint(.oval(32, 25, 38, 31), pink)
        context.eyes(32, 21, apart: 18, size: 2.3, closedLeft: isLit, closedRight: isLit)
        for x in [17.5, 46.5] { context.fill(.circle(x, 28, 3), with: .color(Color(hex: 0xEE7088).opacity(0.7))) }
        context.paint(.oval(32, 28, 16, 11), pink.darker(0.08), outline: 1.3)
        for x in [29.0, 35] { context.fill(.oval(x, 28, 2.6, 4.4), with: .color(hoof.darker(0.3))) }
        context.smile(32, 35, width: 9, depth: 2.6)
        // The clover comes up when the pig has something to celebrate.
        let hand: (CGFloat, CGFloat) = isLit ? (55, 31) : (39, 55)
        context.tube(.curve([(19, 43), (20, 49), (26, 51)]), 5, pink, edge: 8)
        context.ink(.line([hand, (hand.0, hand.1 - 6)]), 2.4, Paint.forest)
        context.tube(.curve([(45, 43), isLit ? (52, 40) : (46, 50), hand]), 5, pink, edge: 8)
        cloverLeaves(hand.0, hand.1 - 10, reach: 9, cloverGreen, outline: 1, context)
    }

    private static func midnightClock(_ isLit: Bool, _ context: GraphicsContext) {
        hook(8, context)
        context.ball(32, 37, 25, Paint.gold)
        context.paint(.circle(32, 37, 19.5), isLit ? paleGold : Paint.shade, outline: 1.2)
        for hour in 0..<12 {
            let angle = Double(hour) * .pi / 6 - .pi / 2
            let isQuarter = hour.isMultiple(of: 3)
            let inner = isQuarter ? 13.5 : 15.5
            context.ink(
                .line([
                    (32 + cos(angle) * inner, 37 + sin(angle) * inner), (32 + cos(angle) * 17, 37 + sin(angle) * 17),
                ]), isQuarter ? 2.4 : 1.2)
        }
        /// A hand of the clock, turned by degrees from twelve.
        func hand(_ degrees: Double, _ length: Double, _ width: CGFloat, _ color: Color) {
            let angle = (degrees - 90) * .pi / 180
            context.ink(.line([(32, 37), (32 + cos(angle) * length, 37 + sin(angle) * length)]), width, color)
        }
        hand(isLit ? 0 : -5, 9, 4.4, Paint.ink)
        hand(isLit ? 0 : -60, 14, 2.6, Paint.cranberry)
        context.ball(32, 37, 2.8, Paint.gold, outline: 1.2)
        guard isLit else { return }
        for (x, y) in [(9.0, 13.0), (55, 13)] {
            context.fill(.star(x, y, outer: 6, inner: 2, points: 4), with: .color(Paint.warm))
        }
    }
}
