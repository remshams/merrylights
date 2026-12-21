import Observation

/// Lets the lights sing along with other apps. It listens only after the user asked for it, because macOS then wants
/// their permission.
@MainActor
@Observable
public final class ListeningStore {
    struct Settings: Codable, Equatable {
        /// The permission holder that heard something, or empty while the user doesn't want to listen. After an update
        /// macOS may see another app and ask again. The switch is off then, so the question never comes at launch.
        var holder = ""
    }

    private static let key = "listening"
    /// Seconds without a new tone until the music counts as over.
    static let patience = 3.0

    private let preferences: any PreferenceStorage
    private let audio: any SystemAudio
    /// macOS doesn't say whether the user gave the permission. Only a tone proves it, so the switch is saved then.
    private var settings: Settings {
        didSet { if settings != oldValue { preferences.save(settings, for: Self.key) } }
    }

    /// Whether the user wants the lights to follow other apps.
    public var isOn: Bool {
        didSet {
            guard isOn != oldValue else { return }
            settings.holder = ""
            hasFailed = false
        }
    }
    /// True when macOS can't let the app listen, for another reason than the permission.
    public private(set) var hasFailed = false
    /// False until the first tone since the user turned the switch on.
    public var hasHeard: Bool { !settings.holder.isEmpty }

    @ObservationIgnored private var isListening = false
    /// When each tone last lit its lights.
    @ObservationIgnored private var starts: [Int: Double] = [:]

    public init(preferences: any PreferenceStorage, audio: any SystemAudio) {
        self.preferences = preferences
        self.audio = audio
        let settings = preferences.load(Self.key, fallback: Settings())
        self.settings = settings
        isOn = !settings.holder.isEmpty && settings.holder == audio.permissionHolder
    }

    /// Listens while something needs the tones, and until the first tone in any case, so that macOS asks for the
    /// permission as soon as the user turns the switch on.
    func update(isNeeded: Bool) {
        let shouldListen = isOn && (isNeeded || !hasHeard)
        guard shouldListen != isListening else { return }
        isListening = shouldListen
        starts = [:]
        guard shouldListen else { return audio.stop() }
        audio.start { [weak self] in
            self?.hear($0, at: $1)
        } onFailure: { [weak self] in
            self?.fail()
        }
    }

    /// The tones that still glow and how many seconds ago each one started, or nil while no music plays.
    func notes(at time: Double) -> [(pitch: Int, age: Double)]? {
        guard let latest = starts.values.max(), time - latest < Self.patience else { return nil }
        return starts.map { ($0.key, time - $0.value) }.filter { $0.1 <= Score.fade }
    }

    private func hear(_ tones: [Int], at time: Double) {
        settings.holder = audio.permissionHolder
        // A light flashes at most twice a second, whatever plays.
        for tone in tones where time - (starts[tone] ?? -.infinity) >= Score.shortestRepeat { starts[tone] = time }
    }

    private func fail() {
        isOn = false
        hasFailed = true
        isListening = false
    }
}
