import Foundation

/// A short show that interrupts the lights.
public enum Surprise: String, CaseIterable, Codable, Sendable {
    case sleigh, burnedOutBulb, cat, gingerbreadChase, train, snowballFight, reindeer, northernLights, shootingStar
    case nutcracker, smokerMan, candlePyramid, nikolausBoots, christkind, adventWreath, candleArch, christmasPickle
    case stuckInChimney, penguinRace, yeti, drone, fireworks, champagne, tigerRug, leadPouring
    case tableForOne, tigersTurn, oldYear, pictureRockets

    public var name: String {
        switch self {
        case .sleigh: "Santa's test flight"
        case .burnedOutBulb: "Burned-out bulb"
        case .cat: "The cat"
        case .gingerbreadChase: "Gingerbread on the run"
        case .train: "Toy express"
        case .snowballFight: "Snowball fight"
        case .reindeer: "Curious reindeer"
        case .northernLights: "Northern lights"
        case .shootingStar: "Shooting stars"
        case .nutcracker: "Nussknacker parade"
        case .smokerMan: "The Räuchermännchen"
        case .candlePyramid: "Weihnachtspyramide"
        case .nikolausBoots: "Nikolaus boots"
        case .christkind: "The Christkind"
        case .adventWreath: "Adventskranz"
        case .candleArch: "Schwibbogen"
        case .christmasPickle: "Weihnachtsgurke"
        case .stuckInChimney: "Stuck in the chimney"
        case .penguinRace: "Penguin sled race"
        case .yeti: "Yeti"
        case .drone: "Present drone"
        case .fireworks: "Fireworks"
        case .champagne: "Champagne"
        case .tigerRug: "Tiger rug"
        case .leadPouring: "Bleigießen"
        case .tableForOne: "Table for one"
        case .tigersTurn: "The tiger's turn"
        case .oldYear: "The old year won't leave"
        case .pictureRockets: "Picture rockets"
        }
    }

    public var blurb: String {
        switch self {
        case .sleigh: "A sleigh crosses your screen and loses some cargo."
        case .burnedOutBulb: "One bulb takes down the whole string. An elf is on the way."
        case .cat: "She has noticed the dangly things."
        case .gingerbreadChase: "A cookie with places to be, and somebody hungry behind him."
        case .train: "A steam engine pulls presents along the bottom of the screen."
        case .snowballFight: "Two snowmen settle an old argument."
        case .reindeer: "Somebody looks in from the side."
        case .northernLights: "The sky over your desktop turns green for a while."
        case .shootingStar: "Make a wish. Several, if you type fast."
        case .nutcracker: "A wooden soldier marches in, cracks a walnut, and the shells fly into the lights."
        case .smokerMan: "A little wooden man burns incense and blows smoke rings at the lights."
        case .candlePyramid: "A candle pyramid rises. The warm air turns its propeller, slowly at first."
        case .nikolausBoots: "Boots by the door on 6 December. Nikolaus fills them, and somebody gets a twig."
        case .christkind: "The golden angel who brings the presents rings the bell. Presents are ready."
        case .adventWreath: "A wreath with one candle lit for every Advent Sunday so far."
        case .candleArch: "A candle arch from the Ore Mountains rises along the bottom and lights up."
        case .christmasPickle: "A pickle hides in the garland. Most Germans have never heard of this."
        case .stuckInChimney: "The menu bar is a narrower chimney than Santa thought."
        case .penguinRace: "Penguins race along the bottom of the screen on their bellies. One of them trips."
        case .yeti: "Big footprints, then a shy visitor who makes a snow angel."
        case .drone: "Santa tries a delivery drone. The garland is in the way."
        case .fireworks: "Rockets over your desktop. No bang, so the dog can stay."
        case .champagne: "The lucky pig opens a bottle. The cork has other plans."
        case .tigerRug: "The butler serves the drinks. The rug lies in wait."
        case .leadPouring: "Hot metal, cold water, and a shadow that knows your future."
        case .tableForOne: "Four guests, none of them here. Somebody has to drink their champagne."
        case .tigersTurn: "The rug has had enough of shoes. It would like to serve now."
        case .oldYear: "The new year has arrived. Its place is still taken."
        case .pictureRockets: "Rockets that can draw. One of them needs a moment."
        }
    }

    /// The surprise plays with the lights on the top side.
    var needsGarland: Bool {
        switch self {
        case .burnedOutBulb, .cat, .christmasPickle, .drone, .nutcracker, .champagne: true
        default: false
        }
    }

    /// The surprises page has a section for each category.
    public var category: SurpriseCategory {
        switch self {
        case .sleigh, .gingerbreadChase, .train, .stuckInChimney, .drone: .christmas
        case .nutcracker, .smokerMan, .candlePyramid, .nikolausBoots, .christkind, .adventWreath, .candleArch,
            .christmasPickle:
            .german
        case .burnedOutBulb, .cat, .snowballFight, .reindeer, .northernLights, .shootingStar, .penguinRace, .yeti:
            .winter
        case .fireworks, .champagne, .tigerRug, .leadPouring, .tableForOne, .tigersTurn, .oldYear, .pictureRockets:
            .newYear
        }
    }

    /// How long the show runs, in seconds.
    public var duration: Double {
        switch self {
        case .sleigh: 15
        case .burnedOutBulb: 17
        case .cat: 11
        case .gingerbreadChase: 11
        case .train: 20
        case .snowballFight: 14
        case .reindeer: 9
        case .northernLights: 22
        case .shootingStar: 8
        case .nutcracker: 13
        case .smokerMan: 14
        case .candlePyramid: 18
        case .nikolausBoots: 16
        case .christkind: 12
        case .adventWreath: 14
        case .candleArch: 15
        case .christmasPickle: 12
        case .stuckInChimney: 13
        case .penguinRace: 11
        case .yeti: 15
        case .drone: 14
        case .fireworks: 17
        case .champagne: 14
        case .tigerRug: 20
        case .leadPouring: 16
        case .tableForOne: 28
        case .tigersTurn: 22
        case .oldYear: 24
        case .pictureRockets: 27.3
        }
    }
}

/// What a surprise belongs to. It decides when the surprise turns up by itself.
public enum SurpriseCategory: CaseIterable, Sendable {
    case christmas, german, newYear, winter

    public var name: String {
        switch self {
        case .christmas: "Christmas"
        case .german: "German Christmas"
        case .newYear: "New Year"
        case .winter: "Winter"
        }
    }

    /// The occasion during which the surprises turn up by themselves. Nil means always.
    public var occasion: Occasion? {
        switch self {
        case .christmas, .german: .christmas
        case .newYear: .newYear
        case .winter: nil
        }
    }
}

/// A surprise that is running, or one that the user stopped and that goes away.
public struct Performance: Equatable, Sendable {
    /// Seconds that a stopped surprise takes to go away.
    public static let farewell = 0.9

    public let surprise: Surprise
    public let start: Date
    public let seed: Int
    /// The candles that burn on the Adventskranz, worked out once so that the show doesn't change at midnight.
    public let adventSundays: Int
    /// The year that is coming, or that has just begun on 1 January. Worked out once too.
    public let newYear: Int
    /// What the Bleigießen reads from the metal.
    public let fortune: Fortune
    /// When the user stopped it. Nil while it plays.
    public private(set) var stoppedAt: Date?

    public init(
        surprise: Surprise, start: Date, seed: Int = 0, fortune: Fortune = .snail,
        calendar: Calendar = .autoupdatingCurrent
    ) {
        self.surprise = surprise
        self.start = start
        self.seed = seed
        self.fortune = fortune
        adventSundays = AdventSundays.count(on: start, calendar: calendar)
        newYear = NewYearCountdown.year(on: start, calendar: calendar)
    }

    /// Seconds of the show until `date`. A stopped show stands still.
    public func elapsed(at date: Date) -> Double { (stoppedAt ?? date).timeIntervalSince(start) }

    /// Seconds since the user stopped the show, or nil while it plays.
    public func sinceStop(at date: Date) -> Double? { stoppedAt.map(date.timeIntervalSince) }

    /// Only the first stop counts.
    public mutating func stop(at date: Date) { stoppedAt = stoppedAt ?? date }

    /// Also true when the clock stepped back to before the start, or the show would freeze until the clock catches up.
    func isOver(at date: Date) -> Bool {
        if let age = sinceStop(at: date) { return !(-1..<Self.farewell).contains(age) }
        return !(-1..<surprise.duration).contains(elapsed(at: date))
    }
}

/// How often surprises happen on their own.
public enum SurprisePace: String, CaseIterable, Codable, Sendable {
    case never, rarely, sometimes, often

    public var name: String {
        switch self {
        case .never: "Only when I ask"
        case .rarely: "About once an hour"
        case .sometimes: "Every 15 minutes or so"
        case .often: "Every few minutes"
        }
    }

    /// The shortest and longest wait between two surprises, in seconds.
    var wait: ClosedRange<Double>? {
        switch self {
        case .never: nil
        case .rarely: 2700...4500
        case .sometimes: 600...1200
        case .often: 120...300
        }
    }
}

/// Deals out surprises or fortunes: every one comes up once before any comes up again.
struct Deck<Card: Equatable> {
    /// What the cards were shuffled from.
    private var pool: [Card] = []
    private var cards: [Card] = []
    private var lastDealt: Card?

    /// Starts again when the cards run out or `newPool` differs from the last deal.
    mutating func deal(from newPool: [Card], using random: inout SeededRandom) -> Card {
        if cards.isEmpty || newPool != pool {
            pool = newPool
            cards = newPool.shuffled(using: &random)
            // A new deck must not start with the card that ended the old one.
            if cards.last == lastDealt { cards.swapAt(0, cards.count - 1) }
        }
        let card = cards.removeLast()
        lastDealt = card
        return card
    }

    /// Takes out a card the user just asked for, so it doesn't turn up by itself right after.
    mutating func discard(_ card: Card) {
        cards.removeAll { $0 == card }
        lastDealt = card
    }
}
