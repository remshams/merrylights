import Foundation

extension Calendar {
    /// 25 December of a year.
    func christmasDay(in year: Int) -> Date? { date(from: DateComponents(year: year, month: 12, day: 25)) }
}
