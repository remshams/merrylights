import Observation

/// The user's weather.
@MainActor
@Observable
public final class SnowStore {
    struct Settings: Codable, Equatable {
        var isOn = true
        var amount = 0.4
        var windiness = 0.3
        var settles = true
    }

    private static let key = "snow"
    private let preferences: any PreferenceStorage
    private var settings: Settings {
        didSet { if settings != oldValue { preferences.save(settings, for: Self.key) } }
    }
    /// Goes up with every squall. Each screen starts one when it sees a new number.
    public private(set) var squallCount = 0

    public init(preferences: any PreferenceStorage) {
        self.preferences = preferences
        settings = preferences.load(Self.key, fallback: Settings())
    }

    public var isOn: Bool {
        get { settings.isOn }
        set { settings.isOn = newValue }
    }
    public var amount: Double {
        get { settings.amount }
        set { settings.amount = newValue }
    }
    public var windiness: Double {
        get { settings.windiness }
        set { settings.windiness = newValue }
    }
    /// Snow stays on windows, the Dock and the bottom of the screen.
    public var settles: Bool {
        get { settings.settles }
        set { settings.settles = newValue }
    }

    public func startSquall() {
        guard isOn else { return }
        squallCount += 1
    }
}
