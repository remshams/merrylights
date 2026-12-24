import MerryCore
import SwiftUI

/// A snowy village at night. The night show, the panel and the advent calendar share it.
enum VillageArt {
    private struct House {
        /// A fraction of the picture.
        let place: CGPoint
        let scale: CGFloat
        let wall: UInt32
        let isChurch: Bool
    }

    private static let houses = [
        House(place: CGPoint(x: 0.08, y: 0.765), scale: 0.62, wall: 0x7A4B3A, isChurch: false),
        House(place: CGPoint(x: 0.2, y: 0.74), scale: 0.72, wall: 0x8C3B3B, isChurch: false),
        House(place: CGPoint(x: 0.33, y: 0.715), scale: 0.95, wall: 0x6E6A86, isChurch: true),
        House(place: CGPoint(x: 0.46, y: 0.75), scale: 0.66, wall: 0x3F6B5B, isChurch: false),
        House(place: CGPoint(x: 0.93, y: 0.755), scale: 0.74, wall: 0x8A6238, isChurch: false),
        House(place: CGPoint(x: 0.12, y: 0.875), scale: 1.05, wall: 0xA04438, isChurch: false),
        House(place: CGPoint(x: 0.4, y: 0.865), scale: 0.95, wall: 0x4A5F8F, isChurch: false),
    ]
    /// The middle of the clock on the church, from the foot of its tower.
    private static let dial = CGPoint(x: 0, y: -156)
    /// The foot of the big tree, or of the year at New Year.
    private static let squarePlace = CGPoint(x: 0.7, y: 0.87)

    /// What a shadow on the snow looks like.
    static let shadow = Color(hex: 0x4D5F99).opacity(0.5)

    private static func unit(_ size: CGSize) -> CGFloat { min(size.width / 1600, size.height / 900) }

    static func moon(_ size: CGSize) -> (center: CGPoint, radius: CGFloat) {
        (CGPoint(x: size.width * 0.89, y: size.height * 0.15), 62 * unit(size))
    }

    // MARK: Still parts

    static func drawSky(size: CGSize, in context: GraphicsContext) {
        let full = Path(CGRect(origin: .zero, size: size))
        context.fill(
            full,
            with: .linearGradient(
                Gradient(colors: [
                    Color(hex: 0x070B24), Color(hex: 0x14204D), Color(hex: 0x2E3F7C), Color(hex: 0x6B6FA6),
                ]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height * 0.75)))
        let moon = moon(size)
        context.glow(at: moon.center, radius: moon.radius * 5, color: Color(hex: 0xBFD4FF), strength: 0.75)
        context.ball(moon.center.x, moon.center.y, moon.radius, Color(hex: 0xFFF4D6), outline: 0)
        for (x, y, radius) in [(-0.35, -0.2, 0.2), (0.3, 0.25, 0.15), (0.1, -0.5, 0.1), (-0.15, 0.45, 0.12)] {
            context.fill(
                .circle(moon.center.x + x * moon.radius, moon.center.y + y * moon.radius, radius * moon.radius),
                with: .color(Color(hex: 0xD9C9A0).opacity(0.5)))
        }
    }

    /// Everything in front of the sky: the hills, the houses and the square.
    static func drawLand(of village: Village, size: CGSize, in context: GraphicsContext) {
        hills(size, in: context)
        for (index, house) in houses.enumerated() {
            draw(house, seed: index, hasWreath: village == .christmas, size: size, in: context)
        }
        let square = inPlace(squarePlace, scale: 1, size: size, in: context)
        switch village {
        case .christmas:
            tree(in: square)
            darkWindows(size, in: context)
            darkTreeLights(in: square)
        case .newYear(let year):
            darkWindows(size, in: context)
            NewYearSquare.draw(year: year, in: square)
        }
        foreground(of: village, size, in: context)
    }

    private static func ridge(_ size: CGSize, _ heights: [CGFloat]) -> Path {
        let step = size.width / CGFloat(heights.count - 1)
        var path = Path.curve(heights.enumerated().map { (CGFloat($0) * step, size.height * $1) })
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.addLine(to: CGPoint(x: 0, y: size.height))
        path.closeSubpath()
        return path
    }

    private static func hills(_ size: CGSize, in context: GraphicsContext) {
        func fill(_ path: Path, _ top: UInt32, _ bottom: UInt32, from: CGFloat) {
            context.fill(
                path,
                with: .linearGradient(
                    Gradient(colors: [Color(hex: top), Color(hex: bottom)]),
                    startPoint: CGPoint(x: 0, y: size.height * from),
                    endPoint: CGPoint(x: 0, y: size.height * (from + 0.28))))
        }
        fill(ridge(size, [0.62, 0.5, 0.58, 0.44, 0.56, 0.47, 0.6, 0.5, 0.57]), 0x8F9BCB, 0x5A66A0, from: 0.44)
        pines(size, count: 46, y: 0.655, height: 46, color: Color(hex: 0x33427A), salt: 30, in: context)
        fill(ridge(size, [0.68, 0.64, 0.66, 0.63, 0.67, 0.64, 0.68]), 0xB9C6E8, 0x7F8FC4, from: 0.62)
        pines(size, count: 26, y: 0.73, height: 74, color: Color(hex: 0x22335F), salt: 31, in: context)
        fill(ridge(size, [0.72, 0.745, 0.72, 0.75, 0.73, 0.74, 0.73]), 0xDCE6F7, 0x9FB0DA, from: 0.72)
    }

    private static func pines(
        _ size: CGSize, count: Int, y: CGFloat, height: CGFloat, color: Color, salt: Int, in context: GraphicsContext
    ) {
        for index in 0..<count {
            let x = (CGFloat(index) + scatter(index, salt)) / CGFloat(count) * size.width
            let tall = height * unit(size) * (0.6 + 0.7 * scatter(index, salt + 5))
            let base = size.height * (y + 0.02 * scatter(index, salt + 9))
            for (from, width) in [(1.0, 0.24), (0.72, 0.32), (0.42, 0.4)] {
                context.fill(
                    .polygon([
                        (x, base - tall * from), (x - tall * width, base - tall * (from - 0.44)),
                        (x + tall * width, base - tall * (from - 0.44)),
                    ]),
                    with: .color(color))
                context.ink(
                    .line([(x, base - tall * from), (x - tall * width * 0.6, base - tall * (from - 0.26))]),
                    1.6 * unit(size),
                    .white.opacity(0.4))
            }
        }
    }

    private static func inPlace(_ place: CGPoint, scale: CGFloat, size: CGSize, in context: GraphicsContext)
        -> GraphicsContext
    {
        var local = context
        local.translateBy(x: place.x * size.width, y: place.y * size.height)
        local.scaleBy(x: scale * unit(size), y: scale * unit(size))
        return local
    }

    /// Where a point of something `inPlace` is in the picture.
    private static func spot(_ x: CGFloat, _ y: CGFloat, of place: CGPoint, scale: CGFloat, size: CGSize) -> CGPoint {
        CGPoint(x: place.x * size.width + x * scale, y: place.y * size.height + y * scale)
    }

    private static func draw(
        _ house: House, seed: Int, hasWreath: Bool, size: CGSize, in context: GraphicsContext
    ) {
        let local = inPlace(house.place, scale: house.scale, size: size, in: context)
        let wall = Color(hex: house.wall)
        local.fill(.oval(0, 4, 230, 26), with: .color(shadow))
        if house.isChurch {
            local.paint(.box(-28, -190, 56, 190), wall, outline: 2)
            local.paint(.polygon([(-38, -186), (0, -300), (38, -186)]), Paint.snow, outline: 2)
            local.ink(.line([(0, -326), (0, -298)]), 4, Paint.gold)
            local.ink(.line([(-8, -316), (8, -316)]), 4, Paint.gold)
            local.paint(.circle(dial.x, dial.y, 15), Paint.warm, outline: 2)
        }
        let left: CGFloat = house.isChurch ? 20 : -80
        local.paint(.box(left, -84, 160, 84), wall, outline: 2)
        if !house.isChurch {
            local.paint(.box(left + 108, -166, 24, 50), Color(hex: 0x6B3A30), outline: 2)
            local.paint(.box(left + 103, -172, 34, 10, round: 5), Paint.snow, outline: 1.4)
        }
        local.paint(.polygon([(left - 16, -80), (left + 80, -152), (left + 176, -80)]), Paint.snow, outline: 2)
        local.paint(
            .polygon([(left + 10, -80), (left + 80, -130), (left + 150, -80)]), wall.darker(0.12), outline: 1.4)
        for x in stride(from: left - 8, to: left + 172, by: 15) {
            let drop = 8 + 12 * scatter(Int(x) + seed, 40)
            local.fill(.polygon([(x, -80), (x + 4, -80 + drop), (x + 8, -80)]), with: .color(Paint.ice))
        }
        local.paint(.box(left + 66, -50, 30, 50, round: 3), Color(hex: 0x4B2A1C), outline: 2)
        guard hasWreath else { return }
        local.ink(.circle(left + 81, -34, 7), 4, Paint.pine.lighter(0.1))
        local.fill(.circle(left + 81, -27, 2.4), with: .color(Paint.cranberry))
    }

    private static func windows(of house: House) -> [CGRect] {
        let left: CGFloat = house.isChurch ? 20 : -80
        let all = [
            CGRect(x: left + 16, y: -58, width: 34, height: 32), CGRect(x: left + 112, y: -58, width: 34, height: 32),
            CGRect(x: left + 69, y: -112, width: 24, height: 22),
        ]
        return house.isChurch ? Array(all.dropFirst()) : all
    }

    private static func tree(in local: GraphicsContext) {
        local.fill(.oval(0, 6, 300, 36), with: .color(shadow))
        local.paint(.box(-16, -40, 32, 46), Paint.crust, outline: 2)
        for (index, tier) in treeTiers.enumerated() {
            let (top, width, bottom) = tier
            let color = Color(hex: 0x14603A).lighter(Double(index) * 0.03)
            local.paint(
                .blob([
                    (0, top), (-width * 0.27, (top + bottom) / 2), (-width / 2, bottom), (-width * 0.22, bottom + 10),
                    (0, bottom + 2), (width * 0.22, bottom + 10), (width / 2, bottom),
                    (width * 0.27, (top + bottom) / 2),
                ]),
                color, outline: 2)
            local.ink(
                .curve([
                    (-width * 0.47, bottom - 3), (-width * 0.22, bottom + 5), (0, bottom - 3),
                    (width * 0.22, bottom + 5), (width * 0.47, bottom - 3),
                ]), 7, Paint.snow)
        }
        for (index, x) in [-118.0, -74, 78, 122].enumerated() {
            local.picture(at: CGPoint(x: x, y: -14 + abs(x) * 0.1), size: 58) {
                CharmArt.draw(.present, variant: index, isLit: false, in: $0)
            }
        }
    }

    private static let treeTiers: [(CGFloat, CGFloat, CGFloat)] = [
        (-200, 250, -30), (-262, 208, -100), (-320, 160, -168), (-368, 108, -232),
    ]

    private static func foreground(of village: Village, _ size: CGSize, in context: GraphicsContext) {
        let path = ridge(size, [0.9, 0.925, 0.905, 0.935, 0.915, 0.93, 0.9])
        context.fill(
            path,
            with: .linearGradient(
                Gradient(colors: [.white, Color(hex: 0xC6D3F0)]), startPoint: CGPoint(x: 0, y: size.height * 0.9),
                endPoint: CGPoint(x: 0, y: size.height)))
        let people: [(CharmKind, CGFloat, CGFloat, CGFloat, PartyHat)] = [
            (.snowman, 0.27, 0.875, 120, .snowman), (.penguin, 0.56, 0.905, 62, .penguin),
            (.penguin, 0.595, 0.912, 48, .smallPenguin),
        ]
        for (kind, x, y, side, hat) in people {
            var center = CGPoint(x: x * size.width, y: y * size.height)
            // The penguins stand in front of the year, so on a wide screen they stay with it.
            if village != .christmas, kind == .penguin {
                center = onSquare(
                    CGPoint(x: (x - squarePlace.x) * 1600, y: (y - squarePlace.y) * 900), size: size)
            }
            context.picture(at: center, size: side * unit(size)) {
                CharmArt.draw(kind, variant: 0, isLit: true, in: $0)
                if village != .christmas { hat.draw(in: $0) }
            }
        }
        guard village == .christmas else { return }
        context.picture(at: CGPoint(x: 0.86 * size.width, y: 0.89 * size.height), size: 100 * unit(size)) {
            CharmArt.draw(.reindeer, variant: 0, isLit: true, in: $0)
        }
    }

    /// The windows while their light is off.
    private static func darkWindows(_ size: CGSize, in context: GraphicsContext) {
        let frame = Color(hex: 0x3A2418)
        for house in houses {
            let local = inPlace(house.place, scale: house.scale, size: size, in: context)
            for window in windows(of: house) {
                local.fill(Path(window), with: .color(Paint.gold.mix(with: Paint.warm, by: 0.86)))
                local.ink(Path(window), 3, frame)
                local.ink(.line([(window.midX, window.minY), (window.midX, window.maxY)]), 2, frame)
                local.ink(.line([(window.minX, window.midY), (window.maxX, window.midY)]), 2, frame)
                local.paint(.box(window.minX - 3, window.maxY, window.width + 6, 5, round: 2), Paint.snow, outline: 0)
            }
        }
    }

    /// The tree's star and its bulbs while they are off.
    private static func darkTreeLights(in tree: GraphicsContext) {
        for light in treeLightPlaces {
            tree.ball(light.point.x, light.point.y, 6, CharmArt.bulbColors[light.color].darker(0.35), outline: 1)
        }
        tree.paint(.star(treeTop.x, treeTop.y, outer: 25, inner: 11), Color(hex: 0xFFE27A), outline: 2)
    }

    // MARK: Moving parts

    static func addStars(to batch: inout SpriteBatch, size: CGSize, time: Double) {
        for (index, star) in stars.enumerated() {
            let light = Float(0.35 + 0.65 * abs(sin(time * star.tempo + Double(index))))
            let center = CGPoint(x: star.x * size.width, y: star.y * size.height)
            let color = SIMD4<Float>(1, 1, 1, light)
            batch.sprites.append(
                index.isMultiple(of: 17)
                    ? .sparkle(at: center, outer: star.radius * 4, inner: star.radius, color: color)
                    : .disc(at: center, radius: star.radius, color: color))
        }
    }

    private static let stars = (0..<170).map { index in
        (
            x: scatter(index, 50), y: pow(scatter(index, 51), 1.4) * 0.5, tempo: 0.3 + scatter(index, 52),
            radius: 0.7 + scatter(index, 53) * 1.5
        )
    }

    private static let gold = Paint.gold.components
    private static let warm = Paint.warm.components
    private static let ink = Paint.ink.components
    private static let smoke = Color(hex: 0xD6DDF2).components
    private static let treeLights = CharmArt.bulbColors.map { ($0.components, $0.lighter(0.25).components) }

    /// The light in the windows, chimney smoke, the hands of the church clock and the lights on the square.
    static func addLife(
        to batch: inout SpriteBatch, of village: Village, churchClock: ChurchClock, size: CGSize, time: Double
    ) {
        for (index, house) in houses.enumerated() {
            addLife(of: house, seed: index, to: &batch, size: size, time: time)
            if house.isChurch { addHands(of: churchClock, on: house, to: &batch, size: size) }
        }
        switch village {
        case .christmas: addTreeLights(to: &batch, size: size, time: time)
        case .newYear(let year):
            NewYearSquare.addLights(
                year: year, to: &batch, foot: onSquare(.zero, size: size), unit: unit(size), time: time)
        }
    }

    private static func addTreeLights(to batch: inout SpriteBatch, size: CGSize, time: Double) {
        let unit = unit(size)
        for light in treeLightPlaces {
            let center = onSquare(light.point, size: size)
            let (color, bright) = treeLights[light.color]
            let strength = 0.5 + 0.5 * sin(time * 1.7 + light.phase)
            if strength > 0.4 {
                batch.sprites.append(.disc(at: center, radius: 5.5 * unit, color: bright))
                batch.sprites.append(
                    .disc(
                        at: CGPoint(x: center.x - 2 * unit, y: center.y - 2 * unit), radius: 2 * unit,
                        color: SIMD4(1, 1, 1, 0.6)))
            }
            batch.sprites.append(.glow(at: center, radius: 26 * unit, color: color, strength: strength))
        }
        batch.sprites.append(
            .glow(
                at: onSquare(treeTop, size: size), radius: 110 * unit, color: warm,
                strength: 0.75 + 0.25 * sin(time * 2))
        )
    }

    private static func addHands(
        of clock: ChurchClock, on church: House, to batch: inout SpriteBatch, size: CGSize
    ) {
        let scale = church.scale * unit(size)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            spot(x, y, of: church.place, scale: scale, size: size)
        }
        for (turn, length) in [(clock.hourHand, 6.7), (clock.minuteHand, 10)] {
            let angle = turn * 2 * .pi
            let tip = point(dial.x + sin(angle) * length, dial.y - cos(angle) * length)
            batch.sprites.append(.line(from: point(dial.x, dial.y), to: tip, width: 2 * scale, color: ink))
        }
    }

    private static func addLife(
        of house: House, seed: Int, to batch: inout SpriteBatch, size: CGSize, time: Double
    ) {
        let scale = house.scale * unit(size)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            spot(x, y, of: house.place, scale: scale, size: size)
        }
        let tempo = 2 + scatter(seed, 54) * 3
        for (number, window) in windows(of: house).enumerated() {
            let flicker = 0.86 + 0.14 * sin(time * tempo + Double(number) * 2)
            batch.sprites.append(
                .glow(
                    at: point(window.midX, window.midY), radius: 62 * scale, color: gold, strength: 0.6 * flicker))
        }
        guard !house.isChurch else { return }
        let start = scatter(seed, 55)
        for puff in 0..<6 {
            let age = (time * 0.16 + Double(puff) / 6 + start).truncatingRemainder(dividingBy: 1)
            var color = smoke
            color.w = Float(0.34 * (1 - age))
            batch.sprites.append(
                .disc(
                    at: point(40 + sin(age * 5 + Double(seed)) * 10 + age * 26, -180 - age * 120),
                    radius: (7 + age * 22) * scale, color: color))
        }
    }

    // MARK: Lights that the still and the moving parts share

    private static let treeTop = CGPoint(x: 0, y: -378)

    private static let treeLightPlaces = treeTiers.enumerated().flatMap { row, tier in
        let count = 9 - row * 2
        return (0..<count).map { index in
            let along = (Double(index) + 0.5) / Double(count) * 2 - 1
            return (
                point: CGPoint(x: along * tier.1 * 0.4, y: tier.2 - 26 + (1 - along * along) * 12),
                color: (index + row) % CharmArt.bulbColors.count, phase: Double(index * 3 + row * 5)
            )
        }
    }

    private static func onSquare(_ point: CGPoint, size: CGSize) -> CGPoint {
        spot(point.x, point.y, of: squarePlace, scale: unit(size), size: size)
    }
}
