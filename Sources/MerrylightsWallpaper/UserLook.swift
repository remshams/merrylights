import Foundation
import MerryCore

/// The look the app hands over, kept up to date while the wallpaper shows.
final class UserLook {
    private let files: NightWallpaperFiles?
    private var watcher: (any DispatchSourceFileSystemObject)?
    private(set) var current: NightWallpaperLook

    init(onChange: @escaping (NightWallpaperLook) -> Void) {
        files = Bundle.main.bundleIdentifier.flatMap { try? NightWallpaperFiles(for: $0) }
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
}
