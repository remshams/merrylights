import Foundation

/// How far away New Year is on a local calendar day.
enum NewYearCountdown: Equatable {
    case sleeps(Int)
    case newYearsEve
    case newYearsDay

    init(on date: Date, calendar: Calendar) {
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        switch (day.month, day.day) {
        case (12, 31): self = .newYearsEve
        case (1, 1): self = .newYearsDay
        default:
            let newYear = calendar.date(from: DateComponents(year: (day.year ?? 0) + 1, month: 1, day: 1)) ?? date
            let today = calendar.startOfDay(for: date)
            self = .sleeps(calendar.dateComponents([.day], from: today, to: newYear).day ?? 0)
        }
    }

    var headline: String {
        switch self {
        case .sleeps(let nights): "\(nights) sleeps until New Year"
        case .newYearsEve: "See you at midnight!"
        case .newYearsDay: "Happy New Year!"
        }
    }
}
