import MerryCore
import SwiftUI

/// Where the greeting stands in the night show.
enum GreetingPlace {
    /// Large across the sky.
    case sky
    /// Small between the church and the tree, below the clock of the lock screen.
    case belowClock

    /// The middle of the greeting, as a share of the screen.
    fileprivate var center: UnitPoint {
        switch self {
        case .sky: UnitPoint(x: 0.42, y: 0.27)
        case .belowClock: UnitPoint(x: 0.515, y: 0.385)
        }
    }

    /// The size of the letters, compared with a greeting in the sky.
    fileprivate var scale: CGFloat {
        switch self {
        case .sky: 1
        case .belowClock: 0.46
        }
    }
}

/// One screen of the night show.
final class NightShowScene {
    /// Seconds into the show, when the greeting is written and before the sleigh takes off.
    static let greeted = 8.0
    private static let flyby = 34.0

    private let garland: GarlandScene
    private let greetingPlace: GreetingPlace
    private var snow: Snowfall?
    private var clock = FrameClock()
    private let backdrop = VillageBackdrop()
    private lazy var silhouette = Silhouette()
    private var greeting: Greeting?

    init(sprites: CharmSprites, greetingPlace: GreetingPlace = .sky) {
        garland = GarlandScene(sprites: sprites)
        self.greetingPlace = greetingPlace
    }

    /// Moves the snow and the garland. The show has its own weather, but calm snow stays calm. Call it once per frame
    /// before `sprites`.
    func advance(size: CGSize, to time: Double, look: GarlandLook, isSnowCalm: Bool) {
        let step = clock.step(to: time)
        if snow?.size != size { snow = Snowfall(size: size, seed: 24) }
        snow?.advance(
            by: step,
            weather: Weather(amount: 0.65, wind: 16 * sin(time * 0.2), settles: false, isCalm: isSnowCalm))
        garland.advance(by: step, time: time, look: look, size: size)
    }

    func sprites(size: CGSize, time: Double, greeting text: String, look: GarlandLook) -> [SpriteBatch] {
        var front = SpriteBatch()
        if let snow { SnowArt.addFlakes(snow, to: &front) }
        garland.add(to: &front, time: time, look: look)
        return village(size: size, time: time, greeting: text) + [front]
    }

    /// The show without its snow and garland.
    func village(size: CGSize, time: Double, greeting text: String) -> [SpriteBatch] {
        var village = SpriteBatch()
        VillageArt.addStars(to: &village, size: size, time: time)
        NorthernLights.add(to: &village, size: size, time: time, strength: 0.55 + 0.25 * sin(time * 0.1))
        var life = SpriteBatch()
        VillageArt.addLife(to: &life, size: size, time: time)
        return [
            backdrop.batch(size: size), village, flyPastTheMoon(size: size, time: time), life,
            write(text, size: size, time: time),
        ]
    }

    /// The sleigh crosses the moon as a small silhouette every half minute.
    private func flyPastTheMoon(size: CGSize, time: Double) -> SpriteBatch {
        let progress = (time + 22).truncatingRemainder(dividingBy: Self.flyby) / 16
        guard progress < 1 else { return SpriteBatch() }
        let center = CGPoint(
            x: -260 + progress * (size.width + 520),
            y: VillageArt.moon(size).center.y + sin(progress * 9) * 16 + (0.8 - progress) * size.height * 0.1)
        return silhouette.batch(at: center, angle: -0.06 + cos(progress * 9) * 0.05, time: time)
    }

    /// The greeting writes itself in the first seconds.
    private func write(_ text: String, size: CGSize, time: Double) -> SpriteBatch {
        guard !text.isEmpty else { return SpriteBatch() }
        if greeting?.text != text || greeting?.size != size {
            greeting = Greeting(text, size: size, place: greetingPlace)
        }
        return greeting?.batch(time: time) ?? SpriteBatch()
    }
}

/// Santa's team as a loop of dark images.
private struct Silhouette {
    private static let frames = 24
    private static let scale = 0.62
    /// The team around the sleigh's seat, in points.
    private static let box = CGRect(x: -60 * scale, y: -80 * scale, width: 400 * scale, height: 120 * scale)

    private let sheet: SpriteSheet?

    init() {
        let images = (0..<Self.frames).map { frame in
            let time = SleighShow.loop * Double(frame) / Double(Self.frames)
            let canvas = Canvas { context, _ in
                context.addFilter(.colorMultiply(Color(hex: 0x4A4A6E)))
                context.translateBy(x: -Self.box.minX, y: -Self.box.minY)
                context.scaleBy(x: Self.scale, y: Self.scale)
                SleighShow.drawTeam(time: time, in: context)
            }
            return canvas.cgImage(size: Self.box.size)
        }
        sheet = SpriteSheet(images)
    }

    func batch(at point: CGPoint, angle: Double, time: Double) -> SpriteBatch {
        let turns = time / SleighShow.loop
        let number = Int((turns - turns.rounded(.down)) * Double(Self.frames)) % Self.frames
        let frame = Self.box.offsetBy(dx: point.x, dy: point.y)
        return SpriteBatch(sprites: [.image(number, in: frame).turned(by: angle, around: point)], sheet: sheet)
    }
}

/// The greeting as two images, its glow and its letters.
private struct Greeting {
    let text: String
    let size: CGSize
    private let fontSize: CGFloat
    private let frame: CGRect
    private let sheet: SpriteSheet?

    init(_ text: String, size: CGSize, place: GreetingPlace) {
        self.text = text
        self.size = size
        fontSize = place.scale * min(size.width * 0.085, size.width * 1.35 / CGFloat(max(text.count, 8)))
        let letters = Text(text).font(TextRole.script(fontSize)).fixedSize()
        // Swashes and the glow reach past the box of the text.
        let padded = letters.padding(40 + fontSize * 0.5)
        let glow = padded.foregroundStyle(Paint.gold).blur(radius: fontSize * 0.16)
        let ink = ZStack {
            padded.foregroundStyle(Paint.wine).offset(x: 2 * place.scale, y: 4 * place.scale)
            letters.foregroundStyle(.white)
        }
        let image = glow.cgImage()
        let box = CGSize(width: CGFloat(image?.width ?? 0) / 2, height: CGFloat(image?.height ?? 0) / 2)
        frame = CGRect(
            x: size.width * place.center.x - box.width / 2, y: size.height * place.center.y - box.height / 2,
            width: box.width, height: box.height)
        sheet = SpriteSheet([image, ink.cgImage()])
    }

    func batch(time: Double) -> SpriteBatch {
        let written = min(1, max(0, (time - 0.8) / 3))
        var batch = SpriteBatch(
            sprites: [
                .image(0, in: frame, opacity: 0.75 + 0.15 * sin(time * 1.6), shown: written),
                .image(1, in: frame, shown: written),
            ], sheet: sheet)
        if written < 1, written > 0 {
            let pen = CGPoint(x: frame.minX + frame.width * written, y: frame.midY)
            batch.sprites += [
                .glow(at: pen, radius: fontSize * 0.8, color: Paint.warm.components, strength: 1),
                .sparkle(at: pen, outer: fontSize * 0.2, inner: fontSize * 0.05, color: SIMD4(1, 1, 1, 1)),
            ]
        }
        return batch
    }
}
