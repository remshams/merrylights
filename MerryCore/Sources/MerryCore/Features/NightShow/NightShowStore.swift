import Foundation
import Observation

/// The full-screen winter night that replaces a screen saver.
@MainActor
@Observable
public final class NightShowStore {
    struct Settings: Codable, Equatable {
        /// 0 means the show starts only when the user asks for it.
        var idleMinutes = 10
        /// The Christmas greeting. It has this name since before there was one for New Year.
        var greeting = "Merry Christmas!"
        var newYearGreeting = "Happy New Year!"
    }

    public static let idleChoices: [Int?] = [nil, 2, 5, 10, 20, 30]
    /// The user's hand is still on the mouse right after they start the show, so input ends it only after this.
    static let grace = 1.2
    /// How long to wait before asking again whether an app still keeps the display awake.
    static let displayInUseWait = 30.0
    private static let key = "nightShow"

    private let preferences: any PreferenceStorage
    private let occasions: OccasionStore
    /// Nobody has seen the app yet when it starts on an idle Mac, so the wait begins here.
    private var launch: Date
    private var settings: Settings {
        didSet { if settings != oldValue { preferences.save(settings, for: Self.key) } }
    }
    /// When the running show started, or nil while there is none.
    public private(set) var startedAt: Date?

    public init(preferences: any PreferenceStorage, occasions: OccasionStore, now: Date) {
        self.preferences = preferences
        self.occasions = occasions
        launch = now
        settings = preferences.load(Self.key, fallback: Settings())
    }

    public var isRunning: Bool { startedAt != nil }
    /// Nil means never.
    public var idleMinutes: Int? {
        get { settings.idleMinutes == 0 ? nil : settings.idleMinutes }
        set { settings.idleMinutes = newValue ?? 0 }
    }
    /// The greeting of the occasion on a day. Changing it leaves the other one alone.
    public subscript(greetingOn date: Date) -> String {
        get { settings[keyPath: greeting(on: date)] }
        set { settings[keyPath: greeting(on: date)] = newValue }
    }

    private func greeting(on date: Date) -> WritableKeyPath<Settings, String> {
        switch occasions.occasion(on: date) {
        case .christmas: \.greeting
        case .newYear: \.newYearGreeting
        }
    }

    /// The village of the occasion on a day.
    public func village(on date: Date) -> Village {
        switch occasions.occasion(on: date) {
        case .christmas: .christmas
        case .newYear: .newYear(year: occasions.newYear(on: date))
        }
    }

    /// The rockets over the village at a moment. Each one shows for `life` seconds.
    public func rockets(at date: Date, life: Double) -> [NightRocket] {
        guard occasions.hasFireworks(on: date) else { return [] }
        let midnight = occasions.newYearsMidnight(on: date)
        return RocketTimetable.rockets(
            at: date.timeIntervalSince(midnight), life: life, opening: startedAt?.timeIntervalSince(midnight))
    }

    public func start(now: Date) {
        guard !isRunning else { return }
        startedAt = now
    }

    func stop() { startedAt = nil }

    /// Starts the show when nobody touched the Mac for long enough. Returns the seconds until the next check, or nil
    /// when the show runs or starts only on request. `isDisplayInUse` is true while an app, such as a video player,
    /// keeps the display awake. It is asked only when the show is due.
    public func startWhenIdle(
        now: Date, idleSeconds: Double, isDisplayInUse: @autoclosure () -> Bool
    ) -> Double? {
        guard !isRunning, let idleMinutes else { return nil }
        // The clock can step back, for example when the Mac sets its time from the network.
        launch = min(launch, now)
        let remaining = Double(idleMinutes) * 60 - min(idleSeconds, now.timeIntervalSince(launch))
        guard remaining <= 0 else { return remaining }
        guard !isDisplayInUse() else { return Self.displayInUseWait }
        start(now: now)
        return nil
    }

    /// Ends the show when the user comes back.
    public func noticeInput(now: Date) {
        guard let startedAt, abs(now.timeIntervalSince(startedAt)) > Self.grace else { return }
        stop()
    }
}
