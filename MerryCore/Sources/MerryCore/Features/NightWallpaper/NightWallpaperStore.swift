import Foundation
import Observation

/// Shows the night wallpaper instead of the user's own, and brings that one back.
@MainActor
public protocol WallpaperKeeper: AnyObject {
    /// Shows the night wallpaper until `release` or until the app is gone, even if it crashes. `onFailure` gets the
    /// reason when that doesn't work, or when the user's wallpaper doesn't come back later.
    func hold(onFailure: @escaping @MainActor (String) -> Void)
    /// Brings the user's wallpaper back when an earlier launch couldn't, for example because the Mac lost power.
    func recover(onFailure: @escaping @MainActor (String) -> Void)
    /// Brings the user's wallpaper back.
    func release()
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
            if newValue { hold() } else { keeper?.release() }
        }
    }

    /// Shows the wallpaper at launch when the switch was left on. Otherwise makes sure that the user's own is back.
    public func start() { if isOn { hold() } else { keeper?.recover(onFailure: fail) } }

    /// Passes the user's look on, unless nobody would see it.
    public func wear(_ look: NightWallpaperLook) { if isOn { keeper?.wear(look) } }

    private func hold() { keeper?.hold(onFailure: fail) }

    private var fail: @MainActor (String) -> Void {
        { [weak self] problem in
            self?.settings.isOn = false
            self?.problem = problem
        }
    }
}
