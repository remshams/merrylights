import Foundation
import MerryCore
import notify

/// The look the app hands over, kept up to date while the wallpaper shows.
final class UserLook {
    private let files = Bundle.main.bundleIdentifier.flatMap { try? NightWallpaperFiles(for: $0) }
    private var watcher: (any DispatchSourceFileSystemObject)?
    private(set) var current: NightWallpaperLook

    init(onChange: @escaping (NightWallpaperLook) -> Void) {
        current = files?.readLook() ?? NightWallpaperLook()
        // The app replaces the file, so only its folder can be watched.
        let folder = files.map { open($0.folder.path(percentEncoded: false), O_EVTONLY) } ?? -1
        guard folder >= 0 else {
            WallpaperExtension.log.error("Can't read the user's look, so the wallpaper has the default one")
            return
        }
        let watcher = DispatchSource.makeFileSystemObjectSource(fileDescriptor: folder, eventMask: .write, queue: .main)
        watcher.setEventHandler { [weak self] in
            guard let self, let look = files?.readLook(), look != current else { return }
            current = look
            onChange(look)
        }
        watcher.resume()
        self.watcher = watcher
    }

    /// Tells the `WallpaperGuard` that macOS shows the night.
    func reportShown() { if let files { notify_post(files.shownSignal) } }
}
