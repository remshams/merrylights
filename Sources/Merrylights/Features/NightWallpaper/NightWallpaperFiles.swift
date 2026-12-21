import Foundation
import MerryCore

/// The files and the signal through which the app, the `WallpaperGuard` and the wallpaper extension work together.
struct NightWallpaperFiles {
    let folder: URL
    /// The extension's bundle identifier. Each build of the app has another one.
    private let provider: String

    init(for provider: String) throws {
        folder = try AppFolder.wallpaper.url()
        self.provider = provider
    }

    /// Held by the guard that changes the wallpaper. All copies of the app share it, because two guards at once could
    /// each take the other's night wallpaper for the user's own.
    var lock: URL { folder.appending(path: "lock") }
    /// The user's choices from before the night wallpaper, until they are back. All copies of the app share them too, so
    /// the next one that starts can finish what another one left behind.
    var backup: URL { folder.appending(path: "Wallpaper before the night.plist") }
    var hasBackup: Bool { FileManager.default.fileExists(atPath: backup.path(percentEncoded: false)) }
    /// The Darwin notification that the extension sends when macOS asks it for the picture of a desktop and gets one.
    var shownSignal: String { "\(provider).shown" }
    private var look: URL { folder.appending(path: "Look \(provider).json") }

    func write(_ look: NightWallpaperLook) throws {
        try JSONEncoder().encode(look).write(to: self.look, options: .atomic)
    }

    /// Nil when the app hasn't written it yet or wrote it in another version.
    func readLook() -> NightWallpaperLook? {
        try? JSONDecoder().decode(NightWallpaperLook.self, from: Data(contentsOf: look))
    }
}
