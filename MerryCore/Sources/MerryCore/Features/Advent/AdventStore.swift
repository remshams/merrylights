import Foundation
import Observation

/// Remembers which doors the user opened this year.
@MainActor
@Observable
public final class AdventStore {
    struct Opened: Codable, Equatable {
        var year: Int
        var doors: Set<Int>
    }

    private static let key = "advent"
    private let preferences: any PreferenceStorage
    private let occasions: OccasionStore
    private let calendar: Calendar
    private var opened: Opened {
        didSet { if opened != oldValue { preferences.save(opened, for: Self.key) } }
    }

    public init(
        preferences: any PreferenceStorage, occasions: OccasionStore, calendar: Calendar = .autoupdatingCurrent
    ) {
        self.preferences = preferences
        self.occasions = occasions
        self.calendar = calendar
        opened = preferences.load(Self.key, fallback: Opened(year: 0, doors: []))
    }

    public func canOpen(_ door: Int, on date: Date) -> Bool {
        AdventCalendar.canOpen(door, on: date, calendar: calendar)
    }

    public func isOpen(_ door: Int, on date: Date) -> Bool {
        opened.year == year(of: date) && opened.doors.contains(door)
    }

    /// Today's door, if it can open and is still closed. At New Year the calendar is away and no door waits.
    public func waitingDoor(on date: Date) -> Int? {
        guard occasions.occasion(on: date).hasAdventCalendar else { return nil }
        let today = calendar.component(.day, from: date)
        return canOpen(today, on: date) && !isOpen(today, on: date) ? today : nil
    }

    /// One line about what to do at the calendar today.
    public func hint(on date: Date) -> String {
        if let door = waitingDoor(on: date) { return "Door \(door) is waiting for you." }
        if canOpen(AdventCalendar.days.upperBound, on: date) { return "That was the last door. See you next year." }
        return canOpen(AdventCalendar.days.lowerBound, on: date)
            ? "Come back tomorrow for the next door." : "The first door opens on December 1."
    }

    /// Opens a door and returns its treat, or nil when it isn't time yet.
    @discardableResult
    public func open(_ door: Int, on date: Date) -> AdventTreat? {
        guard canOpen(door, on: date) else { return nil }
        let year = year(of: date)
        if opened.year != year { opened = Opened(year: year, doors: []) }
        opened.doors.insert(door)
        return AdventCalendar.treat(behind: door)
    }

    private func year(of date: Date) -> Int { calendar.component(.year, from: date) }
}
