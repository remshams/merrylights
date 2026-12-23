import Foundation

/// What the app celebrates.
public enum Occasion: CaseIterable, Sendable {
    case christmas, newYear

    /// New Year is 27 December to 1 January. Every other day is Christmas.
    init(on date: Date, calendar: Calendar) {
        self =
            switch (calendar.component(.month, from: date), calendar.component(.day, from: date)) {
            case (12, 27...), (1, 1): .newYear
            default: .christmas
            }
    }

    public var name: String {
        switch self {
        case .christmas: "Christmas"
        case .newYear: "New Year"
        }
    }
}

/// How the user picks the occasion. Automatic goes by the date.
public enum OccasionChoice: String, CaseIterable, Codable, Sendable {
    case automatic, christmas, newYear

    public var name: String {
        switch self {
        case .automatic: "Automatic"
        case .christmas: Occasion.christmas.name
        case .newYear: Occasion.newYear.name
        }
    }
}
