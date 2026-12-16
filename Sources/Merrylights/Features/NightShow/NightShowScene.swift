import MerryCore
import SwiftUI

/// One screen of the night show.
final class NightShowScene {
    private static let flyby = 34.0

    private let garland: GarlandScene
    private var snow: Snowfall?
    private var backdrop: (size: CGSize, image: Image)?
    private var lastTime: Double?

    init(sprites: CharmSprites) { garland = GarlandScene(sprites: sprites) }

    /// Moves the snow and the garland. Call it once per frame before `draw`.
    func advance(size: CGSize, to time: Double, look: GarlandLook) {
        let step = min(max(time - (lastTime ?? time), 0), 0.1)
        lastTime = time
        var snow = snow ?? Snowfall(size: size, seed: 24)
        if snow.size != size { snow = Snowfall(size: size, seed: 24) }
        snow.advance(by: step, weather: Weather(amount: 0.65, wind: 16 * sin(time * 0.2), settles: false))
        self.snow = snow
        garland.advance(by: step, time: time, look: look, size: size)
    }

    func draw(in context: GraphicsContext, size: CGSize, time: Double, greeting: String, look: GarlandLook) {
        if let image = backdrop(size) { context.draw(image, in: CGRect(origin: .zero, size: size)) }
        VillageArt.drawStars(size: size, time: time, in: context)
        NorthernLights.draw(size: size, time: time, strength: 0.55 + 0.25 * sin(time * 0.1), in: context)
        flyPastTheMoon(size: size, time: time, in: context)
        VillageArt.drawLife(size: size, time: time, in: context)
        write(greeting, size: size, time: time, in: context)
        if let snow { SnowArt.drawFlakes(snow, in: context) }
        garland.draw(in: context, time: time, look: look)
    }

    private func backdrop(_ size: CGSize) -> Image? {
        if let backdrop, backdrop.size == size { return backdrop.image }
        let renderer = ImageRenderer(
            content: Canvas { context, size in VillageArt.drawBackdrop(size: size, in: context) }
                .frame(width: size.width, height: size.height))
        renderer.scale = 2
        guard let image = renderer.cgImage.map({ Image(decorative: $0, scale: 2) }) else { return nil }
        backdrop = (size, image)
        return image
    }

    /// The sleigh crosses the moon as a small silhouette every half minute.
    private func flyPastTheMoon(size: CGSize, time: Double, in context: GraphicsContext) {
        let progress = (time + 22).truncatingRemainder(dividingBy: Self.flyby) / 16
        guard progress < 1 else { return }
        let moon = VillageArt.moon(size)
        var sleigh = context
        sleigh.translateBy(
            x: -260 + progress * (size.width + 520),
            y: moon.center.y + sin(progress * 9) * 16 + (0.8 - progress) * size.height * 0.1)
        sleigh.rotate(by: .radians(-0.06 + cos(progress * 9) * 0.05))
        sleigh.scaleBy(x: 0.62, y: 0.62)
        sleigh.addFilter(.colorMultiply(Color(hex: 0x4A4A6E)))
        SleighShow.drawTeam(time: time, in: sleigh)
    }

    private func write(_ greeting: String, size: CGSize, time: Double, in context: GraphicsContext) {
        guard !greeting.isEmpty else { return }
        let fontSize = min(size.width * 0.085, size.width * 1.35 / CGFloat(max(greeting.count, 8)))
        let font = Font.custom("SnellRoundhand-Black", size: fontSize)
        let center = CGPoint(x: size.width * 0.42, y: size.height * 0.27)
        let text = context.resolve(Text(greeting).font(font).foregroundStyle(.white))
        let box = text.measure(in: size)
        // The line writes itself in the first seconds.
        let written = min(1, max(0, (time - 0.8) / 3))
        var ink = context
        ink.clip(
            to: Path(
                CGRect(x: center.x - box.width / 2 - 40, y: 0, width: (box.width + 80) * written, height: size.height)))
        var halo = ink
        halo.addFilter(.blur(radius: fontSize * 0.16))
        halo.opacity = 0.75 + 0.15 * sin(time * 1.6)
        halo.draw(context.resolve(Text(greeting).font(font).foregroundStyle(Paint.gold)), at: center)
        ink.draw(
            context.resolve(Text(greeting).font(font).foregroundStyle(Paint.wine)),
            at: CGPoint(x: center.x + 2, y: center.y + 4))
        ink.draw(
            context.resolve(
                Text(greeting).font(font).foregroundStyle(
                    LinearGradient(colors: [.white, Paint.warm, Paint.gold], startPoint: .top, endPoint: .bottom))),
            at: center)
        if written < 1, written > 0 {
            let pen = CGPoint(x: center.x - box.width / 2 - 40 + (box.width + 80) * written, y: center.y)
            context.glow(at: pen, radius: fontSize * 0.8, color: Paint.warm, strength: 1)
            context.fill(
                .star(pen.x, pen.y, outer: fontSize * 0.2, inner: fontSize * 0.05, points: 4), with: .color(.white))
        }
    }
}
