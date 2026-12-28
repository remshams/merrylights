import MerryCore
import SwiftUI

/// What the overlay shows, read from the stores once per frame.
struct Decorations {
    var look: GarlandLook
    var showsGarland: Bool
    var weather: Weather
    var squallCount: Int
    var performance: Performance?
    var reducesMotion = false
}

/// The decorations of one screen: snow, garland and the running surprise.
final class ScreenScene {
    private let charms: CharmSprites
    /// Nil once a frame shows no garland, so charms that nobody sees can't swing on and keep the frame rate up.
    private var garland: GarlandScene?
    private var snow: Snowfall?
    private var squallCount: Int?
    /// What is left of a stopped surprise. Nil while none goes away or it only fades.
    private var crumble: (performance: Performance, flakes: Crumble)?
    private var clock = FrameClock()

    init(sprites: CharmSprites) { charms = sprites }

    /// True when no snow falls or lies.
    var isSnowClear: Bool { snow?.isClear ?? true }

    /// True while the scene needs new ledges in every frame.
    var followsWindow: Bool { snow?.followsWindow ?? false }

    /// True while snow moves or a surprise crumbles so fast that it needs `FrameRate.following` at once.
    var isFast: Bool { followsWindow || snow?.isSwept == true || crumble != nil }

    func setLedges(_ ledges: [SnowLedge]) { snow?.setLedges(ledges) }

    func noticeSpaceSwitch() { snow?.noticeSpaceSwitch() }

    /// Moves everything to `date`. Call it once per frame before `sprites`.
    func advance(_ decorations: Decorations, size: CGSize, to date: Date) {
        let step = clock.step(to: date.timeIntervalSinceReferenceDate)
        advanceSnow(decorations, by: step, size: size)
        advanceCrumble(decorations, size: size, date: date)
        guard decorations.showsGarland else {
            garland = nil
            return
        }
        let garland = garland ?? GarlandScene(sprites: charms)
        self.garland = garland
        let set = stageSet(decorations, size: size, date: date)
        garland.advance(by: step, to: date, look: look(decorations, in: set), size: size)
    }

    /// Everything except what a surprise shows in front of the garland, see `drawSurprise`.
    func sprites(_ decorations: Decorations, size: CGSize, date: Date) -> [SpriteBatch] {
        var batch = SpriteBatch()
        let set = stageSet(decorations, size: size, date: date)
        set?.addSky(to: &batch)
        if let snow { SnowArt.addFlakes(snow, to: &batch) }
        if decorations.showsGarland {
            garland?.add(to: &batch, look: look(decorations, in: set))
        }
        if let snow {
            SnowArt.addDrifts(snow, to: &batch)
            SnowArt.addCrumbs(snow, to: &batch)
        }
        if let crumble, let age = set?.farewell?.age { crumble.flakes.add(to: &batch, age: age) }
        return [batch]
    }

    func drawSurprise(_ decorations: Decorations, in context: GraphicsContext, size: CGSize, date: Date) {
        stageSet(decorations, size: size, date: date)?.draw(in: context)
    }

    /// True when a figure of the running surprise is at `point` and none of `windows` covers it. Lights in the sky are
    /// none.
    func hasFigure(_ decorations: Decorations, at point: CGPoint, behind windows: [CGRect], size: CGSize, date: Date)
        -> Bool
    {
        guard let set = stageSet(decorations, size: size, date: date), set.surprise.show.hasFigures,
            !windows.contains(where: { $0.contains(point) })
        else { return false }
        return SurprisePicture.hasFigure(set, at: point)
    }

    /// False when `windows` cover everything that the running surprise draws in front of the garland, and every charm
    /// whose light it took. The sky is too large for that.
    func showsSurprise(_ decorations: Decorations, behind windows: [CGRect], size: CGSize, date: Date) -> Bool {
        guard let set = stageSet(decorations, size: size, date: date) else { return false }
        if windows.isEmpty || set.surprise.isSky { return true }
        let picture = SurprisePicture(set, area: CGRect(origin: .zero, size: size), spacing: 20)
        let effects = set.effects
        // The middle of a charm, because charms at the bottom are attached right on the edge, which no window contains.
        let dark =
            set.garland.map { layout in
                layout.charms.filter { effects.power(of: $0) < 1 }.map { $0.center(size: layout.charmSize) }
            } ?? []
        return (picture.pixels.map(\.place) + dark).contains { place in !windows.contains { $0.contains(place) } }
    }

    /// What the motion needs at the moment.
    func frameRate(for surprise: Surprise?) -> FrameRate {
        if isFast { return .following }
        if snow?.isStormy == true || garland?.isSwinging == true { return .lively }
        return surprise?.show.frameRate ?? .smooth
    }

    private func stageSet(_ decorations: Decorations, size: CGSize, date: Date) -> StageSet? {
        decorations.performance.map { performance in
            StageSet(
                size: size, time: max(0, performance.elapsed(at: date)), surprise: performance.surprise,
                seed: performance.seed, garland: decorations.showsGarland ? garland?.layout : nil,
                adventSundays: performance.adventSundays, fortune: performance.fortune, newYear: performance.newYear,
                farewell: performance.sinceStop(at: date).map {
                    Farewell(
                        age: $0, crumbles: performance.surprise.show.hasFigures && !decorations.reducesMotion)
                })
        }
    }

    private func look(_ decorations: Decorations, in set: StageSet?) -> GarlandLook {
        var look = decorations.look
        if let set { look.effects = set.effects }
        return look
    }

    /// Breaks the figures once, right after the stop.
    private func advanceCrumble(_ decorations: Decorations, size: CGSize, date: Date) {
        guard let performance = decorations.performance, let set = stageSet(decorations, size: size, date: date),
            set.farewell?.crumbles == true
        else {
            crumble = nil
            return
        }
        if crumble?.performance != performance { crumble = (performance, Crumble(set)) }
    }

    private func advanceSnow(_ decorations: Decorations, by step: Double, size: CGSize) {
        if snow == nil { snow = Snowfall(size: size, seed: UInt64(size.width)) }
        snow?.resize(to: size)
        if let squallCount, squallCount != decorations.squallCount { snow?.startSquall() }
        squallCount = decorations.squallCount
        snow?.advance(by: step, weather: decorations.weather)
    }
}
