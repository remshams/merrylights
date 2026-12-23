import Foundation

/// What waits behind a door.
public struct AdventTreat: Equatable, Sendable {
    public enum Gift: Equatable, Sendable {
        case surprise(Surprise)
        case carol(Carol.ID)
        case garland(GarlandPreset)

        /// A new garland would replace the user's own, so it waits until the user asks for it.
        public var startsByItself: Bool { if case .garland = self { false } else { true } }
    }

    public let text: String
    public let picture: CharmKind
    public let gift: Gift
}

extension Occasion {
    /// The calendar belongs to Christmas. At New Year it is put away, even with doors that are still closed.
    public var hasAdventCalendar: Bool { self == .christmas }
}

/// The 24 doors of December.
public enum AdventCalendar {
    static let days = 1...24

    /// The doors as they hang on the house, in a mixed order that stays the same every year.
    public static let arrangement: [Int] = [
        7, 19, 2, 12, 23, 15, 10, 4, 21, 1, 17, 8, 14, 24, 5, 11, 20, 3, 18, 9, 13, 6, 22, 16,
    ]

    /// A door opens on its day and stays open for the rest of December.
    static func canOpen(_ door: Int, on date: Date, calendar: Calendar) -> Bool {
        let today = calendar.dateComponents([.month, .day], from: date)
        guard today.month == 12, let day = today.day else { return false }
        return days.contains(door) && door <= day
    }

    public static func treat(behind door: Int) -> AdventTreat {
        treats[min(max(door, days.lowerBound), days.upperBound) - 1]
    }

    private static let treats: [AdventTreat] = [
        .init(
            text: "Door one. Somebody has been waiting for you to open it.", picture: .reindeer,
            gift: .surprise(.reindeer)),
        .init(
            text: "What do snowmen eat for breakfast? Frosted flakes.", picture: .snowman,
            gift: .surprise(.snowballFight)),
        .init(text: "Deck the halls. Or at least the edges.", picture: .holly, gift: .carol(.deckTheHalls)),
        .init(
            text: "The 1995 original needed 560 KB of memory for this much cheer.", picture: .smiley,
            gift: .garland(.classic)),
        .init(text: "All aboard! Presents ride for free.", picture: .present, gift: .surprise(.train)),
        .init(
            text: "Saint Nicholas Day. Check your shoes.", picture: .stocking, gift: .carol(.weWishYou)),
        .init(text: "The cat would like a word about the decorations.", picture: .bauble, gift: .surprise(.cat)),
        .init(
            text: "Why is Santa so good at karate? He has a black belt.", picture: .santa, gift: .garland(.northPole)),
        .init(
            text: "Rudolph started out in 1939, in a free booklet from a department store.", picture: .reindeer,
            gift: .carol(.carolOfTheBells)),
        .init(text: "The cookies have escaped again.", picture: .gingerbread, gift: .surprise(.gingerbreadChase)),
        .init(text: "Turn the big light off for this one.", picture: .lantern, gift: .surprise(.northernLights)),
        .init(
            text: "What do elves learn at school? The elf-abet.", picture: .elf, gift: .surprise(.burnedOutBulb)),
        .init(text: "Saint Lucy's Day. Candles on.", picture: .candle, gift: .garland(.warmWhite)),
        .init(text: "Halfway is behind you. Have a cocoa.", picture: .cocoa, gift: .garland(.bakery)),
        .init(text: "Quick, wish for something.", picture: .star, gift: .surprise(.shootingStar)),
        .init(
            text: "On this day in 1965 two astronauts played Jingle Bells, the first music played in space.",
            picture: .bell, gift: .carol(.jingleBells)),
        .init(
            text: "What do you call an old snowman? Water.", picture: .snowFamily, gift: .garland(.silentNight)),
        .init(text: "Sticky fingers are part of the season.", picture: .candyCane, gift: .garland(.candyLane)),
        .init(
            text: "Good King Wenceslas was a duke. The title came later.", picture: .snowflake,
            gift: .carol(.goodKingWenceslas)),
        .init(text: "It isn't a fire hazard if it's on a screen.", picture: .tree, gift: .carol(.oChristmasTree)),
        .init(
            text: "The longest nights of the year. More time for the lights.", picture: .fairyLight,
            gift: .surprise(.northernLights)),
        .init(
            text: "On this day in 1882 Edward Johnson lit the first electric Christmas tree. It had 80 bulbs.",
            picture: .standardBulb, gift: .surprise(.burnedOutBulb)),
        .init(text: "One last test flight before the big night.", picture: .present, gift: .surprise(.sleigh)),
        .init(
            text: "Silent Night was first sung on this evening in 1818, in Oberndorf near Salzburg. Sleep well.",
            picture: .star, gift: .carol(.silentNight)),
    ]
}
