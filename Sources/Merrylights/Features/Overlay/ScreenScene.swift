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
    private let charms: CharmSprites
    /// Nil while the lights are off, so charms that nobody sees can't swing on and keep the frame rate up.
    private var garland: GarlandScene?
    private var snow: Snowfall?
    private var squallCount: Int?
    private var clock = FrameClock()
    private var hasFastLights = false

    init(sprites: CharmSprites) { charms = sprites }

    /// True when no snow falls or lies.
    var isSnowClear: Bool { snow?.isClear ?? true }

    func setLedges(_ ledges: [SnowLedge]) { snow?.setLedges(ledges) }

    /// Moves everything to `date`. Call it once per frame before `sprites`.
    func advance(_ decorations: Decorations, size: CGSize, to date: Date) {
        let time = date.timeIntervalSinceReferenceDate
        let step = clock.step(to: time)
        advanceSnow(decorations, by: step, size: size)
        hasFastLights =
            decorations.showsGarland && (decorations.look.notes != nil || decorations.look.twinkle.isBrisk)
        guard decorations.showsGarland else {
            garland = nil
            return
        }
        let garland = garland ?? GarlandScene(sprites: charms)
        self.garland = garland
        let set = stageSet(decorations, size: size, date: date)
        garland.advance(by: step, time: time, look: look(decorations, in: set), size: size)
    }

    /// Everything except what a surprise shows in front of the garland, see `drawSurprise`.
    func sprites(_ decorations: Decorations, size: CGSize, date: Date) -> [SpriteBatch] {
        var batch = SpriteBatch()
        let set = stageSet(decorations, size: size, date: date)
        if let set { SurpriseStage.addSky(set, to: &batch) }
        if let snow { SnowArt.addFlakes(snow, to: &batch) }
        if decorations.showsGarland {
            garland?.add(to: &batch, time: date.timeIntervalSinceReferenceDate, look: look(decorations, in: set))
        }
        if let snow { SnowArt.addDrifts(snow, to: &batch) }
        return [batch]
    }

    func drawSurprise(_ decorations: Decorations, in context: GraphicsContext, size: CGSize, date: Date) {
        guard let set = stageSet(decorations, size: size, date: date) else { return }
        SurpriseStage.draw(set, in: context)
    }

    /// What the motion needs at the moment.
    func frameRate(for surprise: Surprise?) -> FrameRate {
        if surprise?.isSky == false || snow?.isStormy == true || garland?.isSwinging == true { return .lively }
        // The northern lights cover the sky, so the user looks at them.
        return hasFastLights || surprise != nil ? .smooth : .calm
    }

    private func stageSet(_ decorations: Decorations, size: CGSize, date: Date) -> StageSet? {
        decorations.performance.map { performance in
            StageSet(
                size: size, time: max(0, performance.elapsed(at: date)), surprise: performance.surprise,
                seed: performance.seed, garland: decorations.showsGarland ? garland?.layout : nil)
        }
    }

    private func look(_ decorations: Decorations, in set: StageSet?) -> GarlandLook {
        var look = decorations.look
        if let set { look.effects = SurpriseStage.effects(set) }
        return look
    }

    private func advanceSnow(_ decorations: Decorations, by step: Double, size: CGSize) {
        if snow?.size != size { snow = Snowfall(size: size, seed: UInt64(size.width)) }
        if let squallCount, squallCount != decorations.squallCount { snow?.startSquall() }
        squallCount = decorations.squallCount
        snow?.advance(by: step, weather: decorations.weather)
    }
}
