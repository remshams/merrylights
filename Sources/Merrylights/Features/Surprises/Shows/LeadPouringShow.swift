import MerryCore
import SwiftUI

/// The German New Year's custom of the Bleigießen: metal melts over a candle, hisses into cold water, and the shadow of
/// what comes out tells the fortune. Here the shadow takes its job seriously and comes alive.
enum LeadPouringShow: SurpriseShow {
    static let stills = [
        (name: "lead-pouring", time: 4.35), (name: "lead-pouring-shadow", time: 8.3),
        (name: "lead-pouring-fortune", time: 11.5),
    ]

    static func emblem(_ box: GraphicsContext) {
        box.fill(.circle(32, 32, 30), with: .color(lightEdge))
        box.fill(.circle(32, 32, 24), with: .color(light))
        var shadow = box
        shadow.translateBy(x: 32, y: 33)
        shadow.scaleBy(x: 0.56, y: 0.56)
        let duck = FortuneFigure.picture(of: .duck)
        shadow.fill(duck.outline, with: .color(shade))
        shadow.fill(duck.holes, with: .color(light))
        shadow.stroke(duck.lines, with: .color(light), lineWidth: 2.4)
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let figure = FortuneFigure.picture(of: set.fortune)
        wall(set, figure, context)
        // The table comes up from below the screen.
        var table = set.mirrored(context)
        table.translateBy(x: set.size.width / 2, y: set.ground - 8 + 270 * (1 - presence(set)))
        candle(set.time, table)
        // While it comes out of the water, its upper part is behind the rim and its lower part behind the glass.
        if set.time > rises, set.time < turns { metal(set, figure, table) }
        bowl(set, figure, table)
        spoon(set, table)
        splash(set, table)
        steam(set, table)
        if set.time >= turns { metal(set, figure, table) }
        scroll(set, context)
    }

    // MARK: Moments

    private static let melts = (start: 1.7, end: 3.0)
    private static let pours = 3.7
    private static let drops = 4.1
    /// The metal comes out of the water.
    private static let rises = 6.0
    private static let turns = 7.1
    /// The splash has become a figure, and its shadow starts to live.
    private static let reads = 8.7
    private static let leaves = 14.9

    private static let light = Color(hex: 0xFFEFC2)
    private static let lightEdge = Color(hex: 0xFFC766)
    private static let shade = Color(hex: 0x4A2412)
    private static let metal = Color(hex: 0xB9C4D6)
    private static let flameX: CGFloat = -190
    private static let water: CGFloat = -72

    private static func presence(_ set: StageSet) -> Double {
        set.ease(0, 0.9) - set.ease(leaves, set.duration - 0.1)
    }

    /// How wide the metal looks. It starts to turn in the water and ends with its face to the light.
    private static func spin(_ set: StageSet) -> CGFloat {
        let turned = cos((min(set.time, reads) - reads) * 5.5)
        let width = 1 + (turned - 1) * set.ease(rises, rises + 0.6)
        return abs(width) < 0.12 ? (width < 0 ? -0.12 : 0.12) : width
    }

    private static func becomes(_ set: StageSet) -> Double { set.ease(turns + 0.3, reads) }

    // MARK: The shadow

    /// Not mirrored, so that a figure always looks the same way.
    private static func wall(_ set: StageSet, _ figure: FortuneFigure, _ context: GraphicsContext) {
        let shines = set.ease(rises, turns) * presence(set)
        guard shines > 0.01 else { return }
        var wall = context
        wall.translateBy(x: set.size.width / 2, y: max(210, set.ground - 455))
        let radius = 205 * (0.6 + 0.4 * shines) + sin(set.time * 2.3) * 3
        wall.fill(
            .circle(0, 0, radius),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: light.opacity(shines), location: 0),
                    .init(color: Color(hex: 0xFFDA8E).opacity(0.97 * shines), location: 0.74),
                    .init(color: lightEdge.opacity(0.8 * shines), location: 0.89),
                    .init(color: lightEdge.opacity(0), location: 1),
                ]), center: .zero, startRadius: 0, endRadius: radius))

        let way = becomes(set)
        var shadow = wall
        // The candle never holds still, so neither does a shadow.
        shadow.translateBy(x: 0, y: 6 + sin(set.time * 2.3) * 2)
        shadow.scaleBy(x: 3.7 * spin(set), y: 3.7)
        guard way >= 1 else {
            let shape = figure.outline(melted: way)
            // Out of focus until the figure is clear.
            for ring in 1...4 {
                shadow.stroke(
                    shape, with: .color(shade.opacity(0.13 * shines)),
                    style: StrokeStyle(lineWidth: CGFloat(ring) * 3.6 * (1 - way), lineJoin: .round))
            }
            shadow.fill(shape, with: .color(shade.opacity((0.65 + 0.25 * way) * shines)))
            return
        }
        let life = set.ease(reads + 0.5, reads + 1.3) - set.ease(leaves - 0.5, leaves)
        let alive = figure.moved(set.fortune, time: set.time - reads - 0.5, amount: life)
        var dark = shadow
        dark.opacity = 0.9 * shines
        dark.drawLayer { layer in
            layer.fill(alive.outline, with: .color(shade))
            layer.ink(alive.extras, 2.6, shade.opacity(life))
        }
        let details = set.ease(reads, reads + 0.4) * shines
        shadow.fill(alive.holes, with: .color(light.opacity(details)))
        shadow.ink(alive.lines, 2.6, light.opacity(details))
    }

    // MARK: The table

    private static func candle(_ time: Double, _ table: GraphicsContext) {
        var candle = table
        candle.translateBy(x: flameX, y: 0)
        let sway = sin(time * 2.3) * 1.6
        candle.glow(at: CGPoint(x: 0, y: -112), radius: 105, color: Paint.candleGlow, strength: 0.8)
        candle.paint(.oval(0, -5, 84, 15), Paint.gold)
        candle.paint(.box(-17, -88, 34, 84, round: 4), Color(hex: 0xFFF4E0))
        candle.paint(
            .blob([(-17, -88), (17, -88), (17, -74), (10, -66), (5, -78), (-6, -76), (-11, -60), (-17, -74)]),
            Paint.snow, outline: 0)
        candle.ink(.line([(0, -88), (sway * 0.3, -97)]), 2.4)
        candle.paint(
            .blob([(-9, -101), (-7, -114), (sway * 2, -136), (8, -114), (9, -101), (0, -94)]), Paint.carrot,
            outline: 1.4)
        candle.fill(
            .blob([(-4.5, -101), (-3, -109), (sway, -121), (4, -109), (4.5, -101), (0, -97)]), with: .color(Paint.warm))
    }

    private static let glass = Path { path in
        path.move(to: CGPoint(x: -100, y: -92))
        path.addCurve(
            to: CGPoint(x: -36, y: 0), control1: CGPoint(x: -100, y: -36), control2: CGPoint(x: -72, y: 0))
        path.addLine(to: CGPoint(x: 36, y: 0))
        path.addCurve(
            to: CGPoint(x: 100, y: -92), control1: CGPoint(x: 72, y: 0), control2: CGPoint(x: 100, y: -36))
        path.closeSubpath()
    }

    /// How much the water boils.
    private static func hiss(_ set: StageSet) -> Double {
        set.ease(drops + 0.3, drops + 0.5) - set.ease(rises, rises + 1.2)
    }

    private static func bowl(_ set: StageSet, _ figure: FortuneFigure, _ table: GraphicsContext) {
        let hiss = hiss(set)
        table.fill(glass, with: .color(Paint.ice.opacity(0.35)))
        table.paint(.oval(0, -92, 200, 26), Paint.ice.lighter(0.4), outline: 1.4)
        var inside = table
        inside.clip(to: glass)
        inside.fill(
            .box(-110, water, 220, 90),
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0x9ED8F5), Color(hex: 0x4E9BD2)]),
                startPoint: CGPoint(x: 0, y: water), endPoint: .zero))
        if set.time > drops + 0.35, set.time < turns {
            metal(set, figure, inside)
            for index in 0..<10 {
                let way = (set.time * 1.3 + scatter(index, 91)).truncatingRemainder(dividingBy: 1)
                inside.ink(
                    .circle((scatter(index, 92) - 0.5) * 120, -10 - 60 * way, 2 + 3 * scatter(index, 93)), 1.2,
                    .white.opacity(0.9 * hiss))
            }
        }
        inside.fill(.box(-110, water, 220, 90), with: .color(Color(hex: 0x6DB9E6).opacity(0.3)))
        table.fill(.oval(0, water, 186, 17 + 5 * hiss), with: .color(Color(hex: 0xD8F1FF).opacity(0.9)))
        for size in [0.35, 0.65, 0.95] {
            table.ink(.oval(0, water, 186 * size, 14 * size), 1.6, Paint.frost.opacity(hiss))
        }
        table.ink(glass, 2)
        table.gloss(.blob([(-86, -76), (-76, -44), (-58, -20), (-64, -42), (-74, -76)]), 0.6)
        table.paint(.box(-102, -97, 204, 8, round: 4), Paint.ice.lighter(0.5), outline: 1.4)
    }

    /// It comes from the left, waits over the flame, empties itself into the bowl and goes back.
    private static func spoon(_ set: StageSet, _ table: GraphicsContext) {
        let (comes, goes) = (set.ease(0.7, 1.6), set.ease(4.9, 5.8))
        guard goes < 1 else { return }
        let place = CGPoint(x: flameX, y: -160).mixed(with: CGPoint(x: -38, y: -192), by: set.ease(melts.end, pours))
        var spoon = table
        spoon.translateBy(x: place.x - 500 * (1 - comes) - 700 * goes, y: place.y - 40 * (1 - comes))
        spoon.rotate(by: .radians(0.75 * (set.ease(pours, drops) - goes)))
        spoon.tube(.curve([(-34, -6), (-80, -12), (-145, -28)]), 9, Paint.crust, edge: 13)
        spoon.paint(
            .blob([(-42, -10), (0, -13), (42, -10), (32, 12), (0, 20), (-32, 12)]), Color(hex: 0x8B94A8), outline: 1.8)
        spoon.paint(.oval(0, -10, 84, 15), Color(hex: 0x5D667C), outline: 1.5)
        if set.time < drops + 0.5 {
            let solid = 1 - set.ease(melts.start, melts.end)
            if solid > 0 {
                lump(
                    FortuneFigure.splash.applying(.init(scaleX: 0.75, y: 0.75 * solid)).offsetBy(
                        dx: 0, dy: -12 - 13 * solid), spoon)
            }
            spoon.fill(.oval(0, -10, 70 * (1 - solid * 0.8), 10), with: .color(metal.lighter(0.4)))
        }
        // The stream, from its upper end to its lower one
        let top = -164 + 96 * set.progress(drops + 0.45, drops + 0.75)
        let end = -164 + 96 * set.progress(drops, drops + 0.3)
        guard end > top else { return }
        table.tube(.line([(-2, top), (0, end)]), 9, Paint.snow, edge: 13)
        table.ink(.line([(2, top), (3, end)]), 3, metal)
    }

    private static func splash(_ set: StageSet, _ table: GraphicsContext) {
        let age = set.time - drops - 0.3
        guard age > 0, age < 0.8 else { return }
        for index in 0..<16 {
            let x = (scatter(index, 84) - 0.5) * 340 * age
            let y = -74 - (190 + 230 * scatter(index, 85)) * age + 560 * age * age
            let radius = (3 + 4 * scatter(index, 86)) * (1 - age / 0.8)
            table.fill(.circle(x, y, radius + 1.4), with: .color(Paint.ink))
            table.fill(.circle(x, y, radius), with: .color(Color(hex: 0xA9DCF7)))
        }
    }

    private static func steam(_ set: StageSet, _ table: GraphicsContext) {
        let life = 1.7
        for (index, born, age) in set.emissions(rate: 16, life: life) where born > drops + 0.3 && born < rises {
            let x = (scatter(index, 81) - 0.5) * 110 + sin(age * 3 + Double(index)) * 14
            let y = -82 - age * 105
            let strength = min(1, age * 5) * (1 - age / life)
            let radius = 12 + age * 26
            table.fill(.circle(x, y, radius + 1.6), with: .color(Paint.iron.opacity(0.18 * strength)))
            table.fill(.circle(x, y, radius), with: .color(.white.opacity(0.75 * strength)))
        }
    }

    /// The metal sinks, comes up again, turns in front of the light, and then lies beside the bowl.
    private static func metal(_ set: StageSet, _ figure: FortuneFigure, _ context: GraphicsContext) {
        let lift = set.ease(rises, turns)
        let down = set.ease(reads + 0.1, reads + 0.9)
        let hiss = hiss(set)
        let above = CGPoint(
            x: sin(set.time * 13) * 3 * hiss, y: -78 + 44 * set.ease(drops + 0.35, drops + 0.9) - 126 * lift)
        let place = above.mixed(with: CGPoint(x: 172, y: -32), by: down)
        var lump = context
        lump.translateBy(x: place.x, y: place.y - 50 * sin(.pi * down))
        lump.scaleBy(x: (0.9 + 0.15 * lift) * spin(set) * (set.isMirrored ? -1 : 1), y: 0.9 + 0.15 * lift)
        self.lump(figure.outline(melted: becomes(set)), lump)
        let details = set.ease(reads, reads + 0.4)
        lump.fill(figure.holes, with: .color(Paint.iron.opacity(details)))
        lump.ink(figure.lines, 1.8, Paint.iron.opacity(details))
    }

    private static func lump(_ path: Path, _ context: GraphicsContext) {
        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: [
                    .white, metal, Color(hex: 0x66738C), metal.lighter(0.4), Color(hex: 0x7B88A0),
                ]), startPoint: CGPoint(x: -26, y: -30), endPoint: CGPoint(x: 26, y: 30)))
        var inside = context
        inside.clip(to: path)
        inside.ink(path.offsetBy(dx: 2.5, dy: 3), 2, .white.opacity(0.75))
        context.ink(path, 1.6)
    }

    // MARK: The fortune

    /// Not mirrored, because it has to be read.
    private static func scroll(_ set: StageSet, _ context: GraphicsContext) {
        let open = set.ease(reads + 0.9, reads + 1.6)
        guard open > 0.01 else { return }
        let name = context.resolve(
            Text(set.fortune.name).font(TextRole.script(34)).foregroundStyle(Paint.wine))
        let meaning = context.resolve(
            Text(set.fortune.meaning).font(.system(size: 19, weight: .medium, design: .serif))
                .foregroundStyle(Paint.ink))
        let room = CGSize(width: 900, height: 100)
        let width = max(name.measure(in: room).width, meaning.measure(in: room).width) + 70
        var scroll = context
        scroll.translateBy(x: set.size.width / 2, y: set.ground - 208 + 340 * (1 - presence(set)))
        var paper = scroll
        paper.clip(to: .box(-width / 2 * open, -80, width * open, 160))
        paper.fill(.box(-width / 2, -46, width, 92), with: .color(Color(hex: 0xFFF8E6)))
        paper.ink(.box(-width / 2 - 9, -46, width + 18, 92))
        paper.ink(.box(-width / 2 + 6, -40, width - 12, 80, round: 4), 1.3, Paint.gold)
        paper.draw(name, at: CGPoint(x: 0, y: -14))
        paper.draw(meaning, at: CGPoint(x: 0, y: 20))
        for side in [-1.0, 1] {
            scroll.paint(.box(side * width / 2 * open - 7, -52, 14, 104, round: 7), Paint.gold)
        }
    }
}
