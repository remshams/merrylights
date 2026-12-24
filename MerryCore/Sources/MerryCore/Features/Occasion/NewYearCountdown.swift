import Foundation

/// How far away New Year is on a local calendar day.
enum NewYearCountdown: Equatable {
    case sleeps(Int)
    case newYearsEve
    case newYearsDay

    init(on date: Date, calendar: Calendar) {
        let day = calendar.dateComponents([.month, .day], from: date)
        switch (day.month, day.day) {
        case (12, 31): self = .newYearsEve
        case (1, 1): self = .newYearsDay
        default:
            let midnight = Self.midnight(on: date, calendar: calendar)
            let today = calendar.startOfDay(for: date)
            self = .sleeps(calendar.dateComponents([.day], from: today, to: midnight).day ?? 0)
        }
    }

    /// The year that it counts to. On 1 January it's the one that just began.
    static func year(on date: Date, calendar: Calendar) -> Int {
        let yesterday = calendar.date(byAdding: .day, value: -1, to: date) ?? date
        return calendar.component(.year, from: yesterday) + 1
    }

    /// When that year begins.
    static func midnight(on date: Date, calendar: Calendar) -> Date {
        calendar.date(from: DateComponents(year: year(on: date, calendar: calendar), month: 1, day: 1)) ?? date
    }

    var headline: String {
        switch self {
        case .sleeps(let nights): "\(nights) sleeps until New Year"
        case .newYearsEve: "See you at midnight!"
        case .newYearsDay: "Happy New Year!"
        }
    }
}
