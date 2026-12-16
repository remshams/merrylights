import MerryCore
import SwiftUI

/// What the overlay shows, read from the stores once per frame.
struct Decorations {
    var look: GarlandLook
    var showsGarland: Bool
    var weather: Weather
    var squallCount: Int
    var performance: Performance?
}

/// The decorations of one screen: snow, garland and the running surprise.
final class ScreenScene {
    /// Frames per second while charms swing or a storm blows.
    private static let livelyFrameRate: Float = 30

    private let garland: GarlandScene
    private var snow: Snowfall?
    private var squallCount: Int?
    private var lastFrame: Date?

    init(sprites: CharmSprites) { garland = GarlandScene(sprites: sprites) }

    /// True when there is nothing to draw, so the overlay can stop its clock.
    var isSnowClear: Bool { snow?.isClear ?? true }

    func setLedges(_ ledges: [SnowLedge]) { snow?.setLedges(ledges) }

    /// Moves everything to `date`. Call it once per frame before `sprites`.
    func advance(_ decorations: Decorations, size: CGSize, to date: Date) {
        let step = min(max(date.timeIntervalSince(lastFrame ?? date), 0), 0.1)
        lastFrame = date
        advanceSnow(decorations, by: step, size: size)
        guard decorations.showsGarland else {
            garland.rest()
            return
        }
        let time = date.timeIntervalSinceReferenceDate
        let set = stageSet(decorations, size: size, date: date)
        garland.advance(by: step, time: time, look: look(decorations, in: set), size: size)
    }

    /// Everything except what a surprise shows in front of the garland, see `drawSurprise`.
    func sprites(_ decorations: Decorations, size: CGSize, date: Date) -> [SpriteBatch] {
        var batch = SpriteBatch()
        let set = stageSet(decorations, size: size, date: date)
        if let set, let surprise = decorations.performance?.surprise {
            SurpriseStage.addSky(of: surprise, set: set, to: &batch)
        }
        if let snow { SnowArt.addFlakes(snow, to: &batch) }
        if decorations.showsGarland {
            garland.add(to: &batch, time: date.timeIntervalSinceReferenceDate, look: look(decorations, in: set))
        }
        if let snow { SnowArt.addDrifts(snow, to: &batch) }
        return [batch]
    }

    func drawSurprise(_ decorations: Decorations, in context: GraphicsContext, size: CGSize, date: Date) {
        guard let surprise = decorations.performance?.surprise,
            let set = stageSet(decorations, size: size, date: date)
        else { return }
        SurpriseStage.draw(surprise, set: set, in: context)
    }

    /// How many frames a second the motion needs. Each one costs as much in macOS's window server as in this app,
    /// however little it changes.
    func frameRate(for surprise: Surprise?) -> Float {
        let isLively = surprise?.isSky == false || snow?.isStormy == true || garland.isSwinging
        return isLively ? Self.livelyFrameRate : SpriteView.calmFrameRate
    }

    private func stageSet(_ decorations: Decorations, size: CGSize, date: Date) -> StageSet? {
        decorations.performance.map { performance in
            StageSet(
                size: size, time: max(0, performance.elapsed(at: date)), duration: performance.surprise.duration,
                seed: performance.seed, garland: decorations.showsGarland ? garland.layout : nil)
        }
    }

    private func look(_ decorations: Decorations, in set: StageSet?) -> GarlandLook {
        var look = decorations.look
        if let surprise = decorations.performance?.surprise, let set {
            look.effects = SurpriseStage.effects(of: surprise, set: set)
        }
        return look
    }

    private func advanceSnow(_ decorations: Decorations, by step: Double, size: CGSize) {
        var snow = snow ?? Snowfall(size: size, seed: UInt64(size.width))
        if snow.size != size { snow = Snowfall(size: size, seed: UInt64(size.width)) }
        if let squallCount, squallCount != decorations.squallCount { snow.startSquall() }
        squallCount = decorations.squallCount
        snow.advance(by: step, weather: decorations.weather)
        self.snow = snow
    }
}
