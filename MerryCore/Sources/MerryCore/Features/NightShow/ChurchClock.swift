import Foundation

/// Where the hands of the clock on the village church point. Like many church clocks, it moves them once a minute, so
/// at midnight both stay at twelve for a whole minute.
public struct ChurchClock: Equatable, Sendable {
    private static let minutesInTurn = 12 * 60

    /// Clockwise from twelve, as a fraction of a turn.
    public let hourHand: Double
    /// Clockwise from twelve, as a fraction of a turn.
    public let minuteHand: Double

    /// It keeps no time of its own, so it is also right after the Mac's clock steps back.
    public init(at date: Date, calendar: Calendar = .autoupdatingCurrent) {
        let (hour, minute) = (calendar.component(.hour, from: date), calendar.component(.minute, from: date))
        hourHand = Double((hour * 60 + minute) % Self.minutesInTurn) / Double(Self.minutesInTurn)
        minuteHand = Double(minute) / 60
    }
}
