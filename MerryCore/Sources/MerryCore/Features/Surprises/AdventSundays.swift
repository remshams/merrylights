import Foundation

/// The Sundays before Christmas, one candle on the Adventskranz for each.
public enum AdventSundays {
    /// The candles on a wreath, one for each Sunday of Advent.
    public static let candles = 4

    /// How many Advent Sundays have come by the day of `date`: 1 to `candles` from the first Sunday of Advent on.
    /// Before it every candle burns, so the wreath is never bare.
    public static func count(on date: Date, calendar: Calendar) -> Int {
        let day = calendar.startOfDay(for: date)
        guard let christmas = calendar.christmasDay(in: calendar.component(.year, from: day)) else { return candles }
        // The last Sunday of Advent is the last Sunday before Christmas Day, even when Christmas is a Sunday.
        let weekday = calendar.component(.weekday, from: christmas)
        let daysBack = weekday == 1 ? 7 : weekday - 1
        guard let last = calendar.date(byAdding: .day, value: -daysBack, to: christmas),
            let first = calendar.date(byAdding: .weekOfYear, value: 1 - candles, to: last), day >= first,
            let days = calendar.dateComponents([.day], from: first, to: day).day
        else { return candles }
        return min(candles, 1 + days / 7)
    }
}
