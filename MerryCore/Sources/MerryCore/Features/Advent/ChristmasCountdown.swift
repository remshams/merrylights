import Foundation

/// How far away Christmas is on a local calendar day.
public enum ChristmasCountdown: Equatable, Sendable {
    case sleeps(Int)
    case christmasEve
    case christmasDay
    case boxingDay

    public init(on date: Date, calendar: Calendar) {
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        switch (day.month, day.day) {
        case (12, 24): self = .christmasEve
        case (12, 25): self = .christmasDay
        case (12, 26): self = .boxingDay
        default:
            let year = (day.year ?? 0) + (day.month == 12 && (day.day ?? 0) > 26 ? 1 : 0)
            let christmas = calendar.date(from: DateComponents(year: year, month: 12, day: 25)) ?? date
            let today = calendar.startOfDay(for: date)
            self = .sleeps(calendar.dateComponents([.day], from: today, to: christmas).day ?? 0)
        }
    }

    public var headline: String {
        switch self {
        case .sleeps(let nights): "\(nights) sleeps until Christmas"
        case .christmasEve: "One more sleep!"
        case .christmasDay: "Merry Christmas!"
        case .boxingDay: "Leftovers day"
        }
    }
}
