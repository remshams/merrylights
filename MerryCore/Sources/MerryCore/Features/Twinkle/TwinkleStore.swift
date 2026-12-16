import Observation

@MainActor
@Observable
public final class TwinkleStore {
    private static let key = "twinkle"
    private let preferences: any PreferenceStorage

    public var twinkle: Twinkle {
        didSet { if twinkle != oldValue { preferences.save(twinkle, for: Self.key) } }
    }

    public init(preferences: any PreferenceStorage) {
        self.preferences = preferences
        twinkle = preferences.load(Self.key, fallback: Twinkle())
    }
}
