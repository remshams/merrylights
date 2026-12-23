/// A ready-made garland.
public enum GarlandPreset: String, CaseIterable, Sendable {
    case classic, northPole, candyLane, bakery, silentNight, warmWhite
    case midnight, luckyCharms

    public var name: String {
        switch self {
        case .classic: "Classic '95"
        case .northPole: "North Pole"
        case .candyLane: "Candy Lane"
        case .bakery: "Gingerbread bakery"
        case .silentNight: "Silent night"
        case .warmWhite: "Warm and quiet"
        case .midnight: "Midnight"
        case .luckyCharms: "Lucky charms"
        }
    }

    /// What the garland is made for. The user can hang it on every day.
    public var occasion: Occasion {
        switch self {
        case .classic, .northPole, .candyLane, .bakery, .silentNight, .warmWhite: .christmas
        case .midnight, .luckyCharms: .newYear
        }
    }

    /// The garland that hangs before the user chooses one, and that a surprise brings along when it needs lights.
    static func standard(for occasion: Occasion) -> GarlandPreset {
        switch occasion {
        case .christmas: .classic
        case .newYear: .midnight
        }
    }

    public var garland: Garland {
        switch self {
        case .classic:
            Self.make(
                top: [.standardBulb, .holly, .icicle, .holly], right: [.chili, .holly, .bauble],
                bottom: [.snowman, .holly, .snowFamily, .holly], left: [.chili, .holly, .bauble], corner: .holly)
        case .northPole:
            Self.make(
                top: [.standardBulb], right: [.santa, .bauble], bottom: [.present, .elf, .present, .reindeer, .tree],
                left: [.reindeer, .bauble], corner: .star)
        case .candyLane:
            Self.make(
                top: [.candyCane, .standardBulb, .standardBulb], right: [.candyCane, .bauble],
                bottom: [.present, .candyCane, .stocking], left: [.candyCane, .bauble], corner: .bell)
        case .bakery:
            Self.make(
                top: [.fairyLight, .star, .fairyLight], right: [.candyCane, .star],
                bottom: [.gingerbread, .cocoa, .gingerbread, .tree], left: [.candyCane, .star], corner: .holly)
        case .silentNight:
            Self.make(
                top: [.icicle, .snowflake, .icicle, .star], right: [.snowflake, .lantern],
                bottom: [.tree, .penguin, .tree, .snowman], left: [.snowflake, .lantern], corner: .snowflake)
        case .warmWhite:
            Self.make(top: [.fairyLight], right: [.fairyLight], bottom: [], left: [.fairyLight], corner: nil)
        case .midnight:
            Self.make(
                top: [.midnightClock, .standardBulb, .rocket, .standardBulb], right: [.rocket, .star],
                bottom: [.rocket, .star, .rocket, .midnightClock], left: [.rocket, .star], corner: .star)
        case .luckyCharms:
            Self.make(
                top: [.clover, .standardBulb, .standardBulb], right: [.rocket, .standardBulb, .clover, .standardBulb],
                bottom: [.luckyPig, .rocket, .luckyPig, .clover],
                left: [.rocket, .standardBulb, .clover, .standardBulb], corner: .star)
        }
    }

    private static func make(
        top: [CharmKind], right: [CharmKind], bottom: [CharmKind], left: [CharmKind], corner: CharmKind?
    ) -> Garland {
        var corners: [Garland.Corner: Charm] = [:]
        if let corner {
            for place in Garland.Corner.allCases { corners[place] = .builtIn(corner) }
        }
        return Garland(
            top: top.map(Charm.builtIn), right: right.map(Charm.builtIn), bottom: bottom.map(Charm.builtIn),
            left: left.map(Charm.builtIn), corners: corners)
    }
}
