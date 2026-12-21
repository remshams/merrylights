import MerryCore

/// Every show. The wallpaper extension draws a few of them itself and doesn't contain this list.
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
        }
    }

    var isSky: Bool { show.isSky }
}
