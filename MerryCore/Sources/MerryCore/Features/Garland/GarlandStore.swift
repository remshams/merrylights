import CoreGraphics
import Foundation
import Observation

/// A picture the user added as a charm of their own.
public struct CustomCharm: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let name: String

    public init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }

    public var charm: Charm { .custom(id) }
}

/// Keeps the pictures behind custom charms.
@MainActor
public protocol CharmPictures: AnyObject {
    /// Copies the picture into the app's own folder. Throws when the file isn't a picture.
    func add(from source: URL, id: UUID) throws
    func remove(_ id: UUID)
}

/// Where the lights hang in the window stack.
public enum GarlandLevel: String, CaseIterable, Codable, Sendable {
    case aboveWindows, onDesktop

    public var name: String {
        switch self {
        case .aboveWindows: "In front of windows"
        case .onDesktop: "On the desktop, behind windows"
        }
    }
}

/// The user's garlands, one for each occasion, and how they look on screen. Both share every setting except the charms.
@MainActor
@Observable
public final class GarlandStore {
    struct Settings: Codable, Equatable {
        /// The Christmas garland. It has this name since before there was one for New Year.
        var garland = GarlandPreset.standard(for: .christmas).garland
        var isOn = true
        var size = 46.0
        var isRetro = false
        var level = GarlandLevel.aboveWindows
        var stepsAside = true
        var fadeShortcut = Shortcut.defaultFade
        var fadedOpacity = GarlandStore.defaultFadedOpacity
        var customCharms: [CustomCharm] = []
    }

    public static let sizes = 28.0...84.0
    /// 0 hides a faded charm. The upper end still looks different from a garland that hasn't faded.
    public nonisolated static let fadedOpacities = 0.0...0.8
    public nonisolated static let defaultFadedOpacity = 0.16
    /// How long the garland shows the faded opacity after the user let go of it, in seconds. Longer than one flash
    /// at `Twinkle.fastestFlashesPerSecond`, so a preview that starts and ends again and again can't flash faster.
    static let fadePreview = 1.5
    private static let key = "garland"
    /// The New Year garland isn't in `Settings`. An older version that finds a charm it doesn't know there drops every
    /// setting, and the Christmas garland with them. That still happens when the user hangs such a charm at Christmas.
    private static let newYearKey = "newYearGarland"

    private var settings: Settings {
        didSet { if settings != oldValue { preferences.save(settings, for: Self.key) } }
    }
    private var newYearGarland: Garland {
        didSet { if newYearGarland != oldValue { preferences.save(newYearGarland, for: Self.newYearKey) } }
    }
    private let preferences: any PreferenceStorage
    private let pictures: any CharmPictures
    private let occasions: OccasionStore
    private let calendar: Calendar
    /// The last time the date changed, as far as the store knows. See `noticeDate`.
    private var today: Date

    public init(
        preferences: any PreferenceStorage, pictures: any CharmPictures, occasions: OccasionStore, now: Date,
        calendar: Calendar = .autoupdatingCurrent
    ) {
        self.preferences = preferences
        self.pictures = pictures
        self.occasions = occasions
        self.calendar = calendar
        today = now
        settings = preferences.load(Self.key, fallback: Settings())
        newYearGarland = preferences.load(Self.newYearKey, fallback: GarlandPreset.standard(for: .newYear).garland)
    }

    /// The occasion whose garland hangs. It follows the user's choice at once, and the date through `noticeDate`.
    public var occasion: Occasion { occasions.occasion(on: today) }

    /// Tells the store what time it is, so the other garland hangs up at midnight. `Season` calls it with every tick,
    /// because who changes the garland has no date to ask with. The views that show the garland draw again after a
    /// change, so the store keeps the time only when a new day begins.
    func noticeDate(_ now: Date) {
        if !calendar.isDate(now, inSameDayAs: today) { today = now }
    }

    /// The garland of the occasion. Changing it leaves the other one alone.
    public var garland: Garland {
        get { self[keyPath: hanging] }
        set { self[keyPath: hanging] = newValue }
    }
    private var hanging: ReferenceWritableKeyPath<GarlandStore, Garland> {
        switch occasion {
        case .christmas: \.settings.garland
        case .newYear: \.newYearGarland
        }
    }

    /// Turning the lights off also ends a locked fade, for the reason `pressFadeShortcut` gives, and the last moment of
    /// a fade preview, so the garland goes at once.
    public var isOn: Bool {
        get { settings.isOn }
        set {
            settings.isOn = newValue
            if !newValue {
                fadeSwitch.unlock()
                lastFadedOpacityChange = nil
            }
        }
    }
    /// The edge length of a charm in points.
    public var size: Double {
        get { settings.size }
        set { settings.size = min(max(newValue, Self.sizes.lowerBound), Self.sizes.upperBound) }
    }
    /// Draws every charm as a 32-pixel icon, as the 1995 app did.
    public var isRetro: Bool {
        get { settings.isRetro }
        set { settings.isRetro = newValue }
    }
    public var level: GarlandLevel {
        get { settings.level }
        set { settings.level = newValue }
    }
    /// The side under the pointer fades and the charms near it turn see-through, so they never hide what the user
    /// wants to click. See `SideFade`.
    public var stepsAside: Bool {
        get { settings.stepsAside }
        set { settings.stepsAside = newValue }
    }

    /// Holding these keys fades every charm on every screen, as the pointer does near one charm.
    public var fadeShortcut: Shortcut {
        get { settings.fadeShortcut }
        set { settings.fadeShortcut = newValue }
    }
    /// Whether the fade shortcut is held or locked. It isn't saved. It changes only through the methods below, so the
    /// rule about the lights holds for every press.
    public private(set) var fadeSwitch = FadeSwitch()

    /// Passes a press of the fade shortcut to `fadeSwitch`. While the lights are off, a double tap can't lock the
    /// fade, so they never come back faint without a sign of why.
    public func pressFadeShortcut(at time: Double) {
        fadeSwitch.press(at: time)
        if !isOn { fadeSwitch.unlock() }
    }
    /// Passes a release of the fade shortcut to `fadeSwitch`.
    public func releaseFadeShortcut(at time: Double) { fadeSwitch.release(at: time) }
    /// True when another app took the fade shortcut first, so holding it does nothing.
    public var isFadeShortcutTaken = false
    /// True while the user records new keys for the fade shortcut. The old keys stop fading the garland meanwhile.
    /// Starting to record ends a lock, even when the user cancels and keeps the old keys, so the garland never stays
    /// faded by keys the user may have forgotten.
    public var isRecordingFadeShortcut = false {
        didSet { if isRecordingFadeShortcut { fadeSwitch = FadeSwitch() } }
    }

    /// How much of a charm shows while it is faded, by the pointer or by the fade shortcut.
    public var fadedOpacity: Double { settings.fadedOpacity }
    /// True while the user holds the slider of `fadedOpacity`, which keeps the fade preview going.
    private var isHoldingFadedOpacity = false
    /// When the user last changed `fadedOpacity` or let go of it. Nil until they do.
    private var lastFadedOpacityChange: Double?

    /// Changes `fadedOpacity` and starts the fade preview. `time` is in seconds on any clock that only moves forward,
    /// the same one for every method of the preview.
    public func setFadedOpacity(_ opacity: Double, at time: Double) {
        settings.fadedOpacity = min(max(opacity, Self.fadedOpacities.lowerBound), Self.fadedOpacities.upperBound)
        lastFadedOpacityChange = time
    }

    /// Keeps the fade preview going until `releaseFadedOpacity`, also while the value stays the same.
    public func holdFadedOpacity() { isHoldingFadedOpacity = true }

    /// Lets the fade preview end after its moment. Changes nothing when the user doesn't hold the slider.
    public func releaseFadedOpacity(at time: Double) {
        guard isHoldingFadedOpacity else { return }
        isHoldingFadedOpacity = false
        lastFadedOpacityChange = time
    }

    /// True during the fade preview, which shows the garland even while the lights are off.
    public func isPreviewingFade(at time: Double) -> Bool {
        isHoldingFadedOpacity || lastFadedOpacityChange.map { time - $0 < Self.fadePreview } ?? false
    }

    /// True while every charm is faded: by the fade shortcut, as `fadeSwitch` says, or by the fade preview, so the
    /// user sees what they set.
    public func isFaded(at time: Double) -> Bool {
        fadeSwitch.isFaded || isPreviewingFade(at: time)
    }

    public var customCharms: [CustomCharm] { settings.customCharms }

    public var preset: GarlandPreset? { GarlandPreset.allCases.first { $0.garland == garland } }

    public func apply(_ preset: GarlandPreset) { garland = preset.garland }

    public func addPicture(from url: URL) throws {
        let custom = CustomCharm(name: url.deletingPathExtension().lastPathComponent)
        try pictures.add(from: url, id: custom.id)
        settings.customCharms.append(custom)
    }

    public func removePicture(_ custom: CustomCharm) {
        settings.garland.takeDownAll(custom.charm)
        newYearGarland.takeDownAll(custom.charm)
        settings.customCharms.removeAll { $0.id == custom.id }
        pictures.remove(custom.id)
    }
}
