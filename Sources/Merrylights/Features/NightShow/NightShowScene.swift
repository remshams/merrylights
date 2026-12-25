import MerryCore
import SwiftUI

/// One screen of the night show.
final class NightShowScene {
    private static let flyby = 34.0
    /// The part of the screen that the rockets rise and burst in, from the top. They start behind the hills.
    private static let skyHeight: CGFloat = 0.8

    private let garland: GarlandScene
    private var snow: Snowfall?
    private var clock = FrameClock()
    private let backdrop = VillageBackdrop()
    private lazy var silhouette = Silhouette()
    private var greeting: Greeting?
    /// What `write` last got, also when it was empty.
    private var greetingText: String?
    /// When the greeting started to write itself, in seconds of the show.
    private var greetingStart = 0.0

    init(sprites: CharmSprites) { garland = GarlandScene(sprites: sprites) }

    /// Moves the snow and the garland. The show has its own weather, but calm snow stays calm. `time` counts the seconds
    /// of the show. Call it once per frame before `sprites`.
    func advance(size: CGSize, to time: Double, date: Date, look: GarlandLook, isSnowCalm: Bool) {
        let step = clock.step(to: time)
        if snow?.size != size { snow = Snowfall(size: size, seed: 24) }
        snow?.advance(
            by: step,
            weather: Weather(amount: 0.65, wind: 16 * sin(time * 0.2), settles: false, isCalm: isSnowCalm))
        garland.advance(by: step, to: date, look: look, size: size)
    }

    func sprites(
        size: CGSize, time: Double, village: Village, churchClock: ChurchClock, rockets: [NightRocket],
        greeting text: String, look: GarlandLook
    ) -> [SpriteBatch] {
        var sky = SpriteBatch()
        VillageArt.addStars(to: &sky, size: size, time: time)
        NorthernLights.add(to: &sky, size: size, time: time, strength: 0.55 + 0.25 * sin(time * 0.1))
        var life = SpriteBatch()
        VillageArt.addLife(to: &life, of: village, churchClock: churchClock, size: size, time: time)
        var front = SpriteBatch()
        if let snow { SnowArt.addFlakes(snow, to: &front) }
        garland.add(to: &front, look: look)
        let still = [backdrop.batch(of: village, size: size)]
        // The rockets are behind the hills and the houses, so the land comes again.
        let flying =
            rockets.isEmpty ? [] : [Self.fireworks(rockets, size: size), backdrop.landBatch(of: village, size: size)]
        return still + flying + [
            sky,
            village == .christmas ? flyPastTheMoon(size: size, time: time) : SpriteBatch(), life,
            write(text, size: size, time: time), front,
        ]
    }

    /// Only a rocket that rises or bursts is fast. The show may run for hours, so it slows down for sinking sparks.
    static func frameRate(for rockets: [NightRocket]) -> FrameRate {
        rockets.contains { $0.age < Fireworks.sinking } ? .lively : .smooth
    }

    /// All rockets in the air. They have a batch of their own, so the tests can count its flashes.
    static func fireworks(_ rockets: [NightRocket], size: CGSize) -> SpriteBatch {
        var batch = SpriteBatch()
        let sky = CGSize(width: size.width, height: size.height * skyHeight)
        for rocket in rockets {
            Fireworks.add(
                Fireworks.Rocket(x: rocket.x, seed: rocket.number, scale: rocket.scale), age: rocket.age, size: sky,
                to: &batch)
        }
        return batch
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

    /// The greeting writes itself in the first seconds, and so does the next one when the occasion changes.
    private func write(_ text: String, size: CGSize, time: Double) -> SpriteBatch {
        if let greetingText, greetingText != text { greetingStart = time }
        greetingText = text
        guard !text.isEmpty else { return SpriteBatch() }
        if greeting?.text != text || greeting?.size != size { greeting = Greeting(text, size: size) }
        return greeting?.batch(time: time - greetingStart) ?? SpriteBatch()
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

    init(_ text: String, size: CGSize) {
        self.text = text
        self.size = size
        fontSize = min(size.width * 0.085, size.width * 1.35 / CGFloat(max(text.count, 8)))
        let letters = Text(text).font(TextRole.script(fontSize)).fixedSize()
        // Swashes and the glow reach past the box of the text.
        let padded = letters.padding(40 + fontSize * 0.5)
        let glow = padded.foregroundStyle(Paint.gold).blur(radius: fontSize * 0.16)
        let ink = ZStack {
            padded.foregroundStyle(Paint.wine).offset(x: 2, y: 4)
            letters.foregroundStyle(.white)
        }
        let image = glow.cgImage()
        let box = CGSize(width: CGFloat(image?.width ?? 0) / 2, height: CGFloat(image?.height ?? 0) / 2)
        frame = CGRect(
            x: size.width * 0.42 - box.width / 2, y: size.height * 0.27 - box.height / 2, width: box.width,
            height: box.height)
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

extension NightShowStore {
    /// The rockets over the village at a moment, from the launch until the last spark is out.
    func rockets(at date: Date) -> [NightRocket] { rockets(at: date, life: Fireworks.life) }
}
