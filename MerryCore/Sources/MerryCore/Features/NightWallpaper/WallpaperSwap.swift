import Foundation

/// What the swap needs from macOS and from the app that asked for it.
@MainActor
public protocol WallpaperSystem: AnyObject {
    func readChoices() throws -> Data
    /// Makes macOS use these choices. It may still save its own old ones over them.
    func useChoices(_ data: Data) throws
    /// The user's choices from before the night, or nil when nothing was saved. Throws when they can't be read.
    func readBackup() throws -> Data?
    func writeBackup(_ data: Data) throws
    func removeBackup() throws
    /// True once macOS shows the night after the last `useChoices`.
    var isNightShown: Bool { get }
    /// True when the app that asked for the night has ended or no longer wants it.
    var isAppDone: Bool { get }
    func wait(seconds: Double)
}

/// Swaps the user's wallpaper for the night and brings it back.
///
/// It can be cut off at any point, by a power cut for example. The user's choices are saved before anything changes and
/// deleted only after they are back, so the next `restore` finishes the job.
@MainActor
public struct WallpaperSwap {
    public enum Failure: LocalizedError {
        case notShown, notRestored, backupLost

        public var errorDescription: String? {
            switch self {
            case .notShown: "macOS didn't show the night wallpaper, so yours is back."
            case .notRestored:
                "macOS didn't take your wallpaper back. Merrylights tries again when it starts the next time."
            case .backupLost:
                "Merrylights can't read the wallpaper it saved for you. Please choose yours again in System Settings."
            }
        }
    }

    static let attempts = 3
    /// How often one attempt looks for the night, and how long it waits in between, in seconds.
    static let looks = 30
    static let pause = 0.2
    /// How long macOS gets to save its old choices over the restored ones, in seconds.
    static let settling = 1.0

    private let system: any WallpaperSystem
    /// The bundle identifier of the extension that draws the night.
    private let provider: String

    public init(system: any WallpaperSystem, provider: String) {
        self.system = system
        self.provider = provider
    }

    /// Shows the night. When that fails, the user's wallpaper is back before this throws, if macOS takes it.
    public func show() throws {
        // Something may be left from a night that was cut off. Its backup knows the user's own wallpaper.
        try restore()
        do { try replace() } catch {
            try restore()
            throw error
        }
    }

    private func replace() throws {
        let own = try WallpaperChoices(system.readChoices())
        try system.writeBackup(own.data())
        let night = try own.showing(provider, at: .now).data()
        for _ in 0..<Self.attempts {
            // Written again each time, because macOS may have saved its old choices over them.
            try system.useChoices(night)
            for _ in 0..<Self.looks {
                if system.isNightShown || system.isAppDone { return }
                system.wait(seconds: Self.pause)
            }
        }
        throw Failure.notShown
    }

    /// Brings the user's wallpaper back where the night still shows. Does nothing when no choices are saved.
    public func restore() throws {
        guard let own = try readBackup() else { return }
        for _ in 0..<Self.attempts {
            // A file that can't be read or written now may work a moment later.
            if (try? restoreOnce(own)) == true { return }
            system.wait(seconds: Self.settling)
        }
        guard try restoreOnce(own) else { throw Failure.notRestored }
    }

    /// Returns true when macOS has the user's choices and nothing is left to do.
    private func restoreOnce(_ own: WallpaperChoices) throws -> Bool {
        guard let restored = try WallpaperChoices(system.readChoices()).restoring(own, insteadOf: provider) else {
            try system.removeBackup()
            return true
        }
        try system.useChoices(restored.data())
        return false
    }

    private func readBackup() throws -> WallpaperChoices? {
        do { return try system.readBackup().map { try WallpaperChoices($0) } } catch {
            // Nothing to bring back. Saving the night over the broken backup would lose the user's wallpaper for good.
            guard try !WallpaperChoices(system.readChoices()).shows(provider) else { throw Failure.backupLost }
            try system.removeBackup()
            return nil
        }
    }
}
