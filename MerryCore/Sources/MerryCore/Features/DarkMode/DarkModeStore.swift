import Foundation
import Observation

/// A decoration that dark mode can switch.
public enum DarkModeEffect: CaseIterable, Codable, Sendable {
    case lights, snow
}

/// Lets macOS's dark mode switch the decorations that the user chose. Dark mode turns them on and light mode turns
/// them off. A switch by hand holds until the mode changes or the app starts again.
@MainActor
@Observable
public final class DarkModeStore {
    struct Settings: Codable, Equatable {
        var isFollowed = false
        var effects: Set<DarkModeEffect> = [.lights]

        /// The effects that dark mode switches now.
        var followers: Set<DarkModeEffect> { isFollowed ? effects : [] }
    }

    private static let key = "darkMode"

    private let preferences: any PreferenceStorage
    private let garland: GarlandStore
    private let snow: SnowStore
    private var settings: Settings {
        didSet {
            guard settings != oldValue else { return }
            preferences.save(settings, for: Self.key)
            switchEffects(settings.followers.subtracting(oldValue.followers))
        }
    }
    /// Whether macOS shows dark mode, or nil until the app says so.
    @ObservationIgnored private var isDark: Bool?

    public init(preferences: any PreferenceStorage, garland: GarlandStore, snow: SnowStore) {
        self.preferences = preferences
        self.garland = garland
        self.snow = snow
        settings = preferences.load(Self.key, fallback: Settings())
    }

    public var isFollowed: Bool {
        get { settings.isFollowed }
        set { settings.isFollowed = newValue }
    }

    /// Whether the user chose the effect. Dark mode switches it only while `isFollowed` is true.
    public subscript(switches effect: DarkModeEffect) -> Bool {
        get { settings.effects.contains(effect) }
        set {
            if newValue { settings.effects.insert(effect) } else { settings.effects.remove(effect) }
        }
    }

    /// Tells the store whether macOS shows dark mode. Only a change of the mode switches the effects.
    public func noticeAppearance(isDark: Bool) {
        guard isDark != self.isDark else { return }
        self.isDark = isDark
        switchEffects(settings.followers)
    }

    private func switchEffects(_ effects: Set<DarkModeEffect>) {
        guard let isDark else { return }
        if effects.contains(.lights) { garland.isOn = isDark }
        if effects.contains(.snow) { snow.isOn = isDark }
    }
}
