import MerryCore
import SwiftUI

/// The space a surprise plays in.
struct StageSet {
    let size: CGSize
    /// Seconds since the show started.
    let time: Double
    let duration: Double
    let seed: Int
    let garland: GarlandLayout?

    /// Every second show runs the other way.
    var isMirrored: Bool { !seed.isMultiple(of: 2) }
    var ground: CGFloat { size.height }

    /// 0 to 1 while `time` goes from `start` to `end`.
    func progress(_ start: Double, _ end: Double) -> Double { min(1, max(0, (time - start) / (end - start))) }

    /// The same with a soft start and stop.
    func ease(_ start: Double, _ end: Double) -> Double {
        let value = progress(start, end)
        return value * value * (3 - 2 * value)
    }

    /// 1 in the middle of the show, fading in and out over `edge` seconds.
    func fade(_ edge: Double) -> Double { min(progress(0, edge), 1 - progress(duration - edge, duration)) }

    /// Maps a path that runs left to right onto the direction of this show.
    func x(_ value: CGFloat) -> CGFloat { isMirrored ? size.width - value : value }
}

/// Draws the running surprise and tells the garland what happens to it.
enum SurpriseStage {
    /// What a surprise shows behind the snow and the garland.
    static func addSky(of surprise: Surprise, set: StageSet, to batch: inout SpriteBatch) {
        guard surprise.isSky else { return }
        NorthernLights.add(to: &batch, size: set.size, time: set.time, strength: set.fade(4))
    }

    /// What a surprise shows in front of them.
    static func draw(_ surprise: Surprise, set: StageSet, in context: GraphicsContext) {
        switch surprise {
        case .sleigh: SleighShow.draw(set, context)
        case .burnedOutBulb: BurnedOutBulbShow.draw(set, context)
        case .cat: CatShow.draw(set, context)
        case .gingerbreadChase: GingerbreadShow.draw(set, context)
        case .train: TrainShow.draw(set, context)
        case .snowballFight: SnowballShow.draw(set, context)
        case .reindeer: ReindeerShow.draw(set, context)
        case .northernLights: break
        case .shootingStar: ShootingStarShow.draw(set, context)
        }
    }

    static func effects(of surprise: Surprise, set: StageSet) -> GarlandEffects {
        switch surprise {
        case .burnedOutBulb: BurnedOutBulbShow.effects(set)
        case .cat: CatShow.effects(set)
        case .reindeer: ReindeerShow.effects(set)
        case .sleigh: SleighShow.effects(set)
        default: GarlandEffects()
        }
    }
}

extension Surprise {
    /// The northern lights have nothing in front of the garland, and they move slowly.
    var isSky: Bool { self == .northernLights }
}
