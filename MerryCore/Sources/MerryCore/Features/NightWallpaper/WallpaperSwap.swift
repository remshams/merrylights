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
/// deleted only after they are back, so the next `restore` finishes the job, in any copy of the app.
@MainActor
public struct WallpaperSwap {
    enum Failure: LocalizedError {
        case notShown, notRestored, backupLost

        var errorDescription: String? {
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
    /// The bundle identifier of the extension that draws the night, which starts with `WallpaperChoices.nights`.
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
        // The file alone proves nothing. A swap that was cut off may have written it without restarting the agent, which
        // then still shows the night and can save it over the file.
        var isUsed = false
        var problem: any Error = Failure.notRestored
        for attempt in 0...Self.attempts {
            do {
                let now = try WallpaperChoices(system.readChoices())
                let restored = now.restoring(own)
                if restored == nil, isUsed { return try system.removeBackup() }
                // The last look only checks whether the last attempt worked.
                if attempt == Self.attempts { break }
                isUsed = false
                try system.useChoices((restored ?? now).data())
                isUsed = true
                problem = Failure.notRestored
            } catch {
                // What can't be read or written now may work a moment later.
                problem = error
            }
            system.wait(seconds: Self.settling)
        }
        throw problem
    }

    private func readBackup() throws -> WallpaperChoices? {
        do { return try system.readBackup().map { try WallpaperChoices($0) } } catch {
            // Nothing to bring back. Saving the night over the broken backup would lose the user's wallpaper for good.
            let now = try WallpaperChoices(system.readChoices())
            guard !now.showsNight else { throw Failure.backupLost }
            try system.useChoices(now.data())
            try system.removeBackup()
            return nil
        }
    }
}
