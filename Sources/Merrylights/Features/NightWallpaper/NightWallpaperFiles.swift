import Foundation
import MerryCore

/// The files and the signal through which the app and the wallpaper extension work together.
nonisolated struct NightWallpaperFiles {
    let folder: URL
    /// The extension's bundle identifier. Each build of the app has another one.
    private let provider: String

    @MainActor init(for provider: String) throws {
        folder = try AppFolder.wallpaper.url()
        self.provider = provider
    }

    /// Held by the copy of the app that changes the wallpaper. All copies share it, because two at once could each take
    /// the other's night wallpaper for the user's own.
    var lock: URL { folder.appending(path: "lock") }
    /// The user's choices from before the night wallpaper, until they are back. All copies of the app share them too, so
    /// the next one that starts can finish what another one left behind.
    var backup: URL { folder.appending(path: "Wallpaper before the night.plist") }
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
