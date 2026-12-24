import Foundation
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
    /// Seconds without a new tone, or without another app that plays, until the music counts as over.
    static let patience = 3.0
    /// Seconds between two looks at the other apps. A look costs a few milliseconds while something plays.
    static let checkInterval = 1.0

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
            hasAsked = false
        }
    }
    /// True while macOS can't let the app listen, for another reason than the permission.
    public private(set) var hasFailed = false
    /// False until the first tone since the user turned the switch on.
    private var hasHeard: Bool { !settings.holder.isEmpty }

    @ObservationIgnored private var isListening = false
    /// True once the user turned the switch on and the app listened, so that macOS asked.
    @ObservationIgnored private var hasAsked = false
    /// The tap hears the music box until the next update stops it, and the box may start between two updates.
    @ObservationIgnored var isMusicBoxPlaying: @MainActor () -> Bool = { false }
    /// Runs when macOS has its answer after the user turned the switch on.
    @ObservationIgnored public var onAnswer: @MainActor () -> Void = {}
    @ObservationIgnored private var lights = ToneLights()
    @ObservationIgnored private var isNeeded = false
    @ObservationIgnored private var isChecking = false
    @ObservationIgnored private var lastCheck = Date.distantPast
    /// Whether another app plays that the lights may follow. Only a report changes it to true.
    @ObservationIgnored private var isMusicOn = false
    /// When the other apps stopped playing, while the music may still go on.
    @ObservationIgnored private var quietSince: Date?
    /// True while the tones would be of use, for the lights or to prove the permission.
    private var wantsTones: Bool { isOn && (isNeeded || !hasHeard) && !isMusicBoxPlaying() }

    public init(preferences: any PreferenceStorage, audio: any SystemAudio) {
        self.preferences = preferences
        self.audio = audio
        let settings = preferences.load(Self.key, fallback: Settings())
        self.settings = settings
        isOn = !settings.holder.isEmpty && settings.holder == audio.permissionHolder
    }

    /// Listens while something needs the tones and another app plays, because macOS shows an indicator while the tap
    /// runs. It also starts as soon as the user turns the switch on, so that macOS asks for the permission at once.
    /// From then until the first tone, any app that plays will do. The tap leaves the music box alone, which proves
    /// nothing, and the Mac may sleep while the tap runs, which would end the song. It leaves calls and a muted Mac
    /// alone too.
    func update(isNeeded: Bool, now: Date) {
        self.isNeeded = isNeeded
        if wantsTones {
            checkOtherApps(now: now)
        } else {
            lastCheck = .distantPast
        }
        startOrStop()
    }

    private func checkOtherApps(now: Date) {
        // A clock that was set back makes the time negative.
        guard !isChecking, abs(now.timeIntervalSince(lastCheck)) >= Self.checkInterval else { return }
        isChecking = true
        lastCheck = now
        audio.checkOtherApps { [weak self] in self?.notice($0, now: now) }
    }

    private func notice(_ otherApps: OtherApps, now: Date) {
        isChecking = false
        // Nothing needs the tones anymore. What the apps do now would be out of date when something does.
        guard lastCheck == now else { return }
        let isOffLimits = otherApps.useMicrophone || otherApps.isMacMuted
        if otherApps.arePlaying || isOffLimits || !isMusicOn {
            quietSince = nil
            isMusicOn = otherApps.arePlaying && !isOffLimits
        } else {
            let start = quietSince ?? now
            quietSince = start
            isMusicOn = abs(now.timeIntervalSince(start)) < Self.patience
        }
        // The next update may be seconds away.
        startOrStop()
    }

    private func startOrStop() {
        let mustAsk = isOn && !hasHeard && !hasAsked
        let shouldListen = mustAsk || wantsTones && isMusicOn
        // Otherwise the tap would open again for what an app did a while ago.
        if shouldListen { hasAsked = true } else { isMusicOn = false }
        guard shouldListen != isListening else { return }
        isListening = shouldListen
        lights = ToneLights()
        guard shouldListen else { return audio.stop() }
        audio.start { [weak self] in
            if mustAsk { self?.onAnswer() }
        } onTones: { [weak self] in
            self?.hear($0, at: $1)
        } onFailure: { [weak self] in
            self?.hasFailed = true
        }
    }

    /// The tones that still glow and how many seconds ago each one started, or nil while no music plays.
    func notes(at time: Double) -> [(pitch: Int, age: Double)]? {
        guard let latest = lights.starts.values.max(), time - latest < Self.patience else { return nil }
        return lights.starts.map { ($0.key, time - $0.value) }.filter { $0.1 <= ToneLights.fade }
    }

    private func hear(_ tones: Set<Int>, at time: Double) {
        // A tone may still arrive between the user's switch and the next update.
        guard isOn, !isMusicBoxPlaying() else { return }
        settings.holder = audio.permissionHolder
        hasFailed = false
        for tone in tones { _ = lights.light(tone, at: time) }
    }
}
