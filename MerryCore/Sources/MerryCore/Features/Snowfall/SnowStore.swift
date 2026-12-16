import CoreGraphics
import Foundation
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
        var isCalm = false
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

    /// Snow for people who get motion sick, see `Weather.isCalm`. There is no wind and no squall. The user chooses it,
    /// whatever the Mac's Reduce Motion setting says.
    public var isCalm: Bool {
        get { settings.isCalm }
        set { settings.isCalm = newValue }
    }

    /// The wind at the garland, where 1 swings the charms visibly.
    public var breeze: Double { isOn && !isCalm ? windiness * 1.6 : 0 }

    /// The weather at a moment, with gusts that come and go. `time` is in seconds.
    public func weather(at time: Double, pointer: CGPoint?) -> Weather {
        let gust = 0.6 + 0.4 * sin(time * 0.13) + 0.3 * sin(time * 0.41)
        return Weather(
            amount: isOn ? amount : 0, wind: windiness * 70 * gust, pointer: pointer, settles: isOn && settles,
            isCalm: isCalm)
    }

    public func startSquall() {
        guard isOn, !isCalm else { return }
        squallCount += 1
    }
}
