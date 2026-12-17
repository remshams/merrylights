import Foundation

/// A short show that interrupts the lights.
public enum Surprise: String, CaseIterable, Codable, Sendable {
    case sleigh, burnedOutBulb, cat, gingerbreadChase, train, snowballFight, reindeer, northernLights, shootingStar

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
        }
    }

    /// The surprise plays with the lights on the top side.
    var needsGarland: Bool { self == .burnedOutBulb || self == .cat }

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
        }
    }
}

/// A surprise that is running.
public struct Performance: Equatable, Sendable {
    public let surprise: Surprise
    public let start: Date
    public let seed: Int
    /// The candles that burn on the Adventskranz, worked out once so that the show doesn't change at midnight.
    public let adventSundays: Int

    public init(surprise: Surprise, start: Date, seed: Int = 0, calendar: Calendar = .autoupdatingCurrent) {
        self.surprise = surprise
        self.start = start
        self.seed = seed
        adventSundays = AdventSundays.count(on: start, calendar: calendar)
    }

    public func elapsed(at date: Date) -> Double { date.timeIntervalSince(start) }

    /// Also true when the clock stepped back to before the start, or the show would freeze until the clock catches up.
    func isOver(at date: Date) -> Bool { !(-1..<surprise.duration).contains(elapsed(at: date)) }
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

/// Deals out surprises like cards: every one comes up once before any comes up again.
struct SurpriseDeck {
    private var cards: [Surprise] = []
    private var lastDealt: Surprise?

    mutating func deal(using random: inout SeededRandom) -> Surprise {
        if cards.isEmpty {
            cards = Surprise.allCases.shuffled(using: &random)
            // A new deck must not start with the card that ended the old one.
            if cards.last == lastDealt { cards.swapAt(0, cards.count - 1) }
        }
        let card = cards.removeLast()
        lastDealt = card
        return card
    }

    /// Takes out a surprise the user just asked for, so it doesn't turn up by itself right after.
    mutating func discard(_ surprise: Surprise) {
        cards.removeAll { $0 == surprise }
        lastDealt = surprise
    }
}
