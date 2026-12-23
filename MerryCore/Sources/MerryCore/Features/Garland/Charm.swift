import Foundation

/// A charm that ships with the app.
public enum CharmKind: String, CaseIterable, Codable, Sendable {
    case standardBulb, fairyLight, lantern, icicle, snowflake, star
    case holly, bauble, bell, candyCane, stocking, present, tree, candle
    case snowman, snowFamily, santa, elf, reindeer, penguin, gingerbread
    case cocoa, chili, smiley
    case rocket, champagne, clover, luckyPig, midnightClock

    private static let newYear: [CharmKind] = [.rocket, .champagne, .clover, .luckyPig, .midnightClock]

    /// Every charm in the order the Workshop lists them. The ones for New Year come first during New Year.
    public static func listed(during occasion: Occasion) -> [CharmKind] {
        switch occasion {
        case .christmas: allCases
        case .newYear: newYear + allCases.filter { !newYear.contains($0) }
        }
    }

    public var name: String {
        switch self {
        case .standardBulb: "Standard bulbs"
        case .fairyLight: "Fairy lights"
        case .lantern: "Lanterns"
        case .icicle: "Icicles"
        case .snowflake: "Snowflakes"
        case .star: "Gold stars"
        case .holly: "Jolly holly"
        case .bauble: "Baubles"
        case .bell: "Jingle bells"
        case .candyCane: "Candy canes"
        case .stocking: "Stockings"
        case .present: "Presents"
        case .tree: "Little trees"
        case .candle: "Candles"
        case .snowman: "Snowman"
        case .snowFamily: "Snow family"
        case .santa: "Santa"
        case .elf: "Elf on duty"
        case .reindeer: "Reindeer"
        case .penguin: "Penguin"
        case .gingerbread: "Gingerbread"
        case .cocoa: "Hot cocoa"
        case .chili: "Chili peppers"
        case .smiley: "Merry faces"
        case .rocket: "Rockets"
        case .champagne: "Champagne"
        case .clover: "Lucky clovers"
        case .luckyPig: "Lucky pig"
        case .midnightClock: "Midnight clock"
        }
    }

    public var blurb: String {
        switch self {
        case .standardBulb: "The big ones from the attic, already untangled."
        case .fairyLight: "Tiny, warm and quiet. Good for office hours."
        case .lantern: "A candle inside, and no fire marshal."
        case .icicle: "They never drip on the keyboard."
        case .snowflake: "No two alike. We checked six of them."
        case .star: "For the top of the tree, or all around it."
        case .holly: "Made for the corners of a screen since 1995."
        case .bauble: "Shiny, round and safe from the cat. Mostly."
        case .bell: "Every time one rings, a build passes."
        case .candyCane: "Hook included."
        case .stocking: "Hung by the menu bar with care."
        case .present: "No peeking until the 25th."
        case .tree: "Doesn't shed."
        case .candle: "Flickers, smells of nothing."
        case .snowman: "Waves when he lights up."
        case .snowFamily: "Frozen all year round."
        case .santa: "He winks. He knows."
        case .elf: "Repairs bulbs between shifts."
        case .reindeer: "The nose is load-bearing."
        case .penguin: "Wrong pole, right attitude."
        case .gingerbread: "Run, run, as fast as you can."
        case .cocoa: "Three marshmallows. Non-negotiable."
        case .chili: "A 1995 tradition nobody can explain."
        case .smiley: "Still smiling after thirty years."
        case .rocket: "The fuse burns. The rocket stays."
        case .champagne: "Bubbly all night, and no headache."
        case .clover: "Four leaves. We counted twice."
        case .luckyPig: "Brings luck. Accepts snacks."
        case .midnightClock: "Strikes twelve all evening, to practice."
        }
    }

    /// A light turns its tip away from the edge it hangs on. Everything else stays upright.
    public var isLight: Bool {
        switch self {
        case .standardBulb, .fairyLight, .icicle, .chili: true
        default: false
        }
    }

    /// Lights fade between off and on. Characters swap between two poses, so a fade would show both at once.
    public var changesPose: Bool {
        switch self {
        case .snowman, .snowFamily, .santa, .elf, .reindeer, .penguin, .gingerbread, .smiley, .bell, .luckyPig,
            .midnightClock:
            true
        default: false
        }
    }

    /// How many color variants the charm cycles through along a side.
    public var variantCount: Int {
        switch self {
        case .standardBulb: 5
        case .bauble, .present, .stocking: 4
        case .chili, .lantern, .smiley: 2
        default: 1
        }
    }
}

/// One thing on the string: a charm that ships with the app, or a picture the user added.
public enum Charm: Hashable, Sendable {
    case builtIn(CharmKind)
    case custom(UUID)

    public var isLight: Bool {
        if case .builtIn(let kind) = self { kind.isLight } else { false }
    }
}

extension Charm: Codable {
    private static let customPrefix = "custom:"

    /// Stored as a string, such as `holly` or `custom:8A6E…`. Drag and drop uses the same text.
    public var token: String {
        switch self {
        case .builtIn(let kind): kind.rawValue
        case .custom(let id): Self.customPrefix + id.uuidString
        }
    }

    public init?(token: String) {
        if let kind = CharmKind(rawValue: token) {
            self = .builtIn(kind)
        } else if token.hasPrefix(Self.customPrefix),
            let id = UUID(uuidString: String(token.dropFirst(Self.customPrefix.count)))
        {
            self = .custom(id)
        } else {
            return nil
        }
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let token = try container.decode(String.self)
        guard let charm = Charm(token: token) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown charm \(token)")
        }
        self = charm
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(token)
    }
}
