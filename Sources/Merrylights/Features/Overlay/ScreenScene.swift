import MerryCore
import SwiftUI

/// What the overlay shows, read from the stores once per frame.
struct Decorations {
    var look: GarlandLook
    var showsGarland = true
    var weather: Weather
    var squallCount = 0
    var performance: Performance?
}

/// The decorations of one screen: snow, garland and the running surprise.
final class ScreenScene {
    private let garland: GarlandScene
    private var snow: Snowfall?
    private var squallCount: Int?
    private var lastFrame: Date?

    init(sprites: CharmSprites) { garland = GarlandScene(sprites: sprites) }

    /// True when there is nothing to draw, so the overlay can stop its clock.
    var isSnowClear: Bool { snow?.isClear ?? true }

    func setLedges(_ ledges: [SnowLedge]) { snow?.setLedges(ledges) }

    /// Moves everything to `date`. Call it once per frame before `draw`.
    func advance(_ decorations: Decorations, size: CGSize, to date: Date) {
        let step = min(max(date.timeIntervalSince(lastFrame ?? date), 0), 0.1)
        lastFrame = date
        let time = date.timeIntervalSinceReferenceDate
        advanceSnow(decorations, by: step, time: time, size: size)
        guard decorations.showsGarland else { return }
        garland.advance(by: step, time: time, look: look(decorations, size: size, date: date), size: size)
    }

    func draw(_ decorations: Decorations, in context: GraphicsContext, size: CGSize, date: Date) {
        let set = stageSet(decorations, size: size, date: date)
        let surprise = decorations.performance?.surprise
        // The sky is behind everything else.
        if let set, surprise == .northernLights { SurpriseStage.draw(.northernLights, set: set, in: context) }
        if let snow { SnowArt.drawFlakes(snow, in: context) }
        if decorations.showsGarland {
            garland.draw(
                in: context, time: date.timeIntervalSinceReferenceDate,
                look: look(decorations, size: size, date: date))
        }
        if let snow { SnowArt.drawDrifts(snow, in: context) }
        if let set, let surprise, surprise != .northernLights {
            SurpriseStage.draw(surprise, set: set, in: context)
        }
    }

    private func stageSet(_ decorations: Decorations, size: CGSize, date: Date) -> StageSet? {
        decorations.performance.map { performance in
            StageSet(
                size: size, time: performance.elapsed(at: date), duration: performance.surprise.duration,
                seed: performance.seed, garland: decorations.showsGarland ? garland.layout : nil)
        }
    }

    private func look(_ decorations: Decorations, size: CGSize, date: Date) -> GarlandLook {
        var look = decorations.look
        if let performance = decorations.performance, let set = stageSet(decorations, size: size, date: date) {
            look.effects = SurpriseStage.effects(of: performance.surprise, set: set)
        }
        return look
    }

    private func advanceSnow(_ decorations: Decorations, by step: Double, time: Double, size: CGSize) {
        var snow = snow ?? Snowfall(size: size, seed: UInt64(size.width))
        if snow.size != size { snow = Snowfall(size: size, seed: UInt64(size.width)) }
        if let squallCount, squallCount != decorations.squallCount { snow.startSquall() }
        squallCount = decorations.squallCount
        var weather = decorations.weather
        weather.wind *= 0.6 + 0.4 * sin(time * 0.13) + 0.3 * sin(time * 0.41)
        snow.advance(by: step, weather: weather)
        self.snow = snow
    }
}
