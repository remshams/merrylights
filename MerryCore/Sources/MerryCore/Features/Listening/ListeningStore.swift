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
    /// Seconds until the first light glows after music starts. A light may have twinkled right before, and that counts
    /// as a flash too.
    static let settling = 1.0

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
    /// True while macOS can't let the app listen, for another reason than the permission.
    public private(set) var hasFailed = false
    /// False until the first tone since the user turned the switch on.
    private var hasHeard: Bool { !settings.holder.isEmpty }

    @ObservationIgnored private var isListening = false
    @ObservationIgnored private var isMusicBoxPlaying = false
    /// When the music started and when its last tone did, or nil before the first tone.
    @ObservationIgnored private var music: (start: Double, latest: Double)?
    @ObservationIgnored private var lights = ToneLights()

    public init(preferences: any PreferenceStorage, audio: any SystemAudio) {
        self.preferences = preferences
        self.audio = audio
        let settings = preferences.load(Self.key, fallback: Settings())
        self.settings = settings
        isOn = !settings.holder.isEmpty && settings.holder == audio.permissionHolder
    }

    /// Listens while something needs the tones, and until the first tone in any case, so that macOS asks for the
    /// permission as soon as the user turns the switch on.
    ///
    /// `isMusicBoxPlaying` because the tap hears the music box too, and macOS may allow that without the permission.
    func update(isNeeded: Bool, isMusicBoxPlaying: Bool = false) {
        self.isMusicBoxPlaying = isMusicBoxPlaying
        let shouldListen = isOn && (isNeeded || !hasHeard)
        guard shouldListen != isListening else { return }
        isListening = shouldListen
        music = nil
        guard shouldListen else { return audio.stop() }
        audio.start { [weak self] in
            self?.hear($0, at: $1)
        } onFailure: { [weak self] in
            self?.hasFailed = true
        }
    }

    /// The tones that still glow and how many seconds ago each one started, or nil while no music plays.
    func notes(at time: Double) -> [(pitch: Int, age: Double)]? {
        guard let music, time - music.latest < Self.patience else { return nil }
        return lights.starts.map { ($0.key, time - $0.value) }.filter { $0.1 <= ToneLights.fade }
    }

    private func hear(_ tones: Set<Int>, at time: Double) {
        // A tone may still arrive between the user's switch and the next update.
        guard isOn, !isMusicBoxPlaying else { return }
        settings.holder = audio.permissionHolder
        hasFailed = false
        guard let music, time - music.latest < Self.patience else {
            self.music = (start: time, latest: time)
            lights = ToneLights()
            return
        }
        self.music?.latest = time
        guard time - music.start >= Self.settling else { return }
        for tone in tones { _ = lights.light(tone, at: time) }
    }
}
