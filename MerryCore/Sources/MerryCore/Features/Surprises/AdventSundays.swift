import Foundation

/// The Sundays before Christmas, one candle on the Adventskranz for each.
public enum AdventSundays {
    /// How many Advent Sundays have come by the day of `date`: 1 to 4 from the first Sunday of Advent on. Before it all
    /// four candles burn, so the wreath is never bare.
    public static func count(on date: Date, calendar: Calendar) -> Int {
        let day = calendar.startOfDay(for: date)
        let year = calendar.component(.year, from: day)
        guard let christmas = calendar.date(from: DateComponents(year: year, month: 12, day: 25)) else { return 4 }
        // The fourth Sunday of Advent is the last Sunday before Christmas Day, even when Christmas is a Sunday.
        let weekday = calendar.component(.weekday, from: christmas)
        let daysBack = weekday == 1 ? 7 : weekday - 1
        guard let fourth = calendar.date(byAdding: .day, value: -daysBack, to: christmas),
            let first = calendar.date(byAdding: .day, value: -21, to: fourth), day >= first,
            let days = calendar.dateComponents([.day], from: first, to: day).day
        else { return 4 }
        return min(4, 1 + days / 7)
    }
}
