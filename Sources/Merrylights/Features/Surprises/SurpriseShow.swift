import MerryCore
import SwiftUI

/// How the app draws one surprise. Each show is a type of its own. `Surprise.show` names the show for every surprise.
protocol SurpriseShow {
    /// Draws the picture on the card of the surprises page, in a 64 by 64 box.
    static func emblem(_ box: GraphicsContext)
    /// Moments worth a picture in `--snapshots`: a file name and seconds since the start.
    static var stills: [(name: String, time: Double)] { get }
    /// True when the show is only sky behind the snow and the garland. It then has no canvas in front.
    static var isSky: Bool { get }
    /// What the overlay needs while the show plays. Only a show without fast motion gets by with `.smooth`.
    static var frameRate: FrameRate { get }
    /// What the show adds behind the snow and the garland.
    static func addSky(_ set: StageSet, to batch: inout SpriteBatch)
    /// What the show draws in front of them.
    static func draw(_ set: StageSet, _ context: GraphicsContext)
    /// What the show does to the garland.
    static func effects(_ set: StageSet) -> GarlandEffects
}

extension SurpriseShow {
    static var isSky: Bool { false }
    static var frameRate: FrameRate { .lively }
    static func addSky(_ set: StageSet, to batch: inout SpriteBatch) {}
    static func draw(_ set: StageSet, _ context: GraphicsContext) {}
    static func effects(_ set: StageSet) -> GarlandEffects { GarlandEffects() }
}

extension Surprise {
    var show: any SurpriseShow.Type {
        switch self {
        case .sleigh: SleighShow.self
        case .burnedOutBulb: BurnedOutBulbShow.self
        case .cat: CatShow.self
        case .gingerbreadChase: GingerbreadShow.self
        case .train: TrainShow.self
        case .snowballFight: SnowballShow.self
        case .reindeer: ReindeerShow.self
        case .northernLights: NorthernLightsShow.self
        case .shootingStar: ShootingStarShow.self
        case .nutcracker: NutcrackerShow.self
        case .smokerMan: SmokerManShow.self
        case .candlePyramid: CandlePyramidShow.self
        case .nikolausBoots: NikolausBootsShow.self
        case .christkind: ChristkindShow.self
        case .adventWreath: AdventWreathShow.self
        case .candleArch: CandleArchShow.self
        case .christmasPickle: ChristmasPickleShow.self
        case .stuckInChimney: ChimneyShow.self
        case .penguinRace: PenguinRaceShow.self
        case .yeti: YetiShow.self
        case .drone: DroneShow.self
        case .fireworks: FireworksShow.self
        case .champagne: ChampagneShow.self
        case .tigerRug: TigerRugShow.self
        case .leadPouring: LeadPouringShow.self
        }
    }

    var isSky: Bool { show.isSky }
}
