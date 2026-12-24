import Foundation
import Observation

/// Knows what the app celebrates on a day. Who asks passes the date, so midnight needs no timer.
@MainActor
@Observable
public final class OccasionStore {
    private static let key = "occasion"

    private let preferences: any PreferenceStorage
    private let calendar: Calendar
    public var choice: OccasionChoice {
        didSet { if choice != oldValue { preferences.save(choice, for: Self.key) } }
    }

    public init(preferences: any PreferenceStorage, calendar: Calendar = .autoupdatingCurrent) {
        self.preferences = preferences
        self.calendar = calendar
        choice = preferences.load(Self.key, fallback: .automatic)
    }

    public func occasion(on date: Date) -> Occasion {
        switch choice {
        case .automatic: Occasion(on: date, calendar: calendar)
        case .christmas: .christmas
        case .newYear: .newYear
        }
    }

    /// Whether something that belongs to an occasion is on by itself on a day. The user can keep what belongs to
    /// Christmas during New Year too.
    func isOn(_ belonging: Occasion, on date: Date, keepsChristmas: Bool) -> Bool {
        belonging == occasion(on: date) || belonging == .christmas && keepsChristmas
    }

    /// The year that the New Year countdown counts to.
    func newYear(on date: Date) -> Int { NewYearCountdown.year(on: date, calendar: calendar) }

    /// The midnight that the New Year countdown counts to. On 1 January it's the one that just passed.
    func newYearsMidnight(on date: Date) -> Date { NewYearCountdown.midnight(on: date, calendar: calendar) }

    /// Whether fireworks belong to a day. New Year has them whatever the user celebrates, and so has every day of a
    /// user who chose New Year.
    func hasFireworks(on date: Date) -> Bool {
        choice == .newYear || Occasion(on: date, calendar: calendar) == .newYear
    }

    /// One line about how far away the holiday is.
    public func countdown(on date: Date) -> String {
        switch occasion(on: date) {
        case .christmas: ChristmasCountdown(on: date, calendar: calendar).headline
        case .newYear: NewYearCountdown(on: date, calendar: calendar).headline
        }
    }
}
