import Foundation
import Observation

/// Shows the night wallpaper instead of the user's own, and brings that one back.
@MainActor
public protocol WallpaperKeeper: AnyObject {
    /// Shows the night wallpaper until `release`. `onFailure` gets the reason when that doesn't work.
    func hold(onFailure: @escaping @MainActor (String) -> Void)
    /// Brings the user's wallpaper back, also when an earlier launch couldn't because it crashed.
    func release(onFailure: @escaping @MainActor (String) -> Void)
    /// Does the same before the app quits, and returns when it's done.
    func releaseAndWait()
    /// Dresses the night wallpaper, now or when it shows up.
    func wear(_ look: NightWallpaperLook)
}

/// The switch for the night wallpaper: the village as the desktop picture, which comes to life on the lock screen.
@MainActor
@Observable
public final class NightWallpaperStore {
    struct Settings: Codable, Equatable {
        /// Off at first, because it replaces something the user chose.
        var isOn = false
    }

    private static let key = "nightWallpaper"

    private let preferences: any PreferenceStorage
    /// Nil in a version of the app that can't change the wallpaper, such as one for the App Store.
    private let keeper: (any WallpaperKeeper)?
    private var settings: Settings {
        didSet { if settings != oldValue { preferences.save(settings, for: Self.key) } }
    }
    /// Why the last try failed, or nil.
    public private(set) var problem: String?

    public init(preferences: any PreferenceStorage, keeper: (any WallpaperKeeper)?) {
        self.preferences = preferences
        self.keeper = keeper
        settings = preferences.load(Self.key, fallback: Settings())
    }

    public var isAvailable: Bool { keeper != nil }

    public var isOn: Bool {
        get { settings.isOn }
        set {
            guard newValue != settings.isOn else { return }
            settings.isOn = newValue
            problem = nil
            start()
        }
    }

    /// Makes the wallpaper match the switch. At launch that also brings back what a crash left behind.
    public func start() { if isOn { keeper?.hold(onFailure: fail) } else { keeper?.release(onFailure: fail) } }

    /// Brings the user's wallpaper back before the app quits. The switch stays on for the next launch.
    public func stop() { keeper?.releaseAndWait() }

    /// Passes the user's look on, unless nobody would see it.
    public func wear(_ look: NightWallpaperLook) { if isOn { keeper?.wear(look) } }

    private var fail: @MainActor (String) -> Void {
        { [weak self] problem in
            self?.settings.isOn = false
            self?.problem = problem
        }
    }
}
