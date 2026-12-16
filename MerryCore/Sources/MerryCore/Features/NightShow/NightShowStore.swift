import Foundation
import Observation

/// The full-screen winter night that replaces a screen saver.
@MainActor
@Observable
public final class NightShowStore {
    struct Settings: Codable, Equatable {
        /// 0 means the show starts only when the user asks for it.
        var idleMinutes = 10
        var greeting = "Merry Christmas!"
    }

    public static let idleChoices: [Int?] = [nil, 2, 5, 10, 20, 30]
    /// The user's hand is still on the mouse right after they start the show, so input ends it only after this.
    static let grace = 1.2
    private static let key = "nightShow"

    private let preferences: any PreferenceStorage
    /// Nobody has seen the app yet when it starts on an idle Mac, so the wait begins here.
    private var launch: Date
    private var settings: Settings {
        didSet { if settings != oldValue { preferences.save(settings, for: Self.key) } }
    }
    /// When the running show started, or nil while there is none.
    public private(set) var startedAt: Date?

    public init(preferences: any PreferenceStorage, now: Date) {
        self.preferences = preferences
        launch = now
        settings = preferences.load(Self.key, fallback: Settings())
    }

    public var isRunning: Bool { startedAt != nil }
    /// Nil means never.
    public var idleMinutes: Int? {
        get { settings.idleMinutes == 0 ? nil : settings.idleMinutes }
        set { settings.idleMinutes = newValue ?? 0 }
    }
    public var greeting: String {
        get { settings.greeting }
        set { settings.greeting = newValue }
    }

    public func start(now: Date) {
        guard !isRunning else { return }
        startedAt = now
    }

    func stop() { startedAt = nil }

    /// Starts the show when nobody touched the Mac for long enough. `isDisplayInUse` is true while an app, such as a
    /// video player, keeps the display awake. It is asked only when the show is due.
    public func tick(now: Date, idleSeconds: Double, isDisplayInUse: @autoclosure () -> Bool) {
        // The clock can step back, for example when the Mac sets its time from the network.
        launch = min(launch, now)
        let idle = min(idleSeconds, now.timeIntervalSince(launch))
        guard !isRunning, let idleMinutes, idle >= Double(idleMinutes) * 60, !isDisplayInUse() else { return }
        start(now: now)
    }

    /// Ends the show when the user comes back.
    public func noticeInput(now: Date) {
        guard let startedAt, abs(now.timeIntervalSince(startedAt)) > Self.grace else { return }
        stop()
    }
}
