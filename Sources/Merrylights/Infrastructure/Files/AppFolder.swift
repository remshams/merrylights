import Foundation

/// The app's folders in Application Support.
nonisolated enum AppFolder: String {
    case charms = "Charms"
    case music = "Music"
    case wallpaper = "Wallpaper"

    /// Creates the folder when it is missing. The wallpaper extension runs in a sandbox and may only read, so there it
    /// throws instead.
    func url() throws -> URL {
        let folder = try Self.support.appending(path: "\(parent)/\(rawValue)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// The Mac has one wallpaper, so every copy of the app shares that folder, also an isolated one.
    private var parent: String { self == .wallpaper ? Isolation.sharedFolder : Isolation.folder }

    private static var support: URL {
        get throws {
            // In the sandbox of the wallpaper extension, `FileManager` names the extension's own folder.
            if Bundle.main.bundleURL.pathExtension == "appex", let user = getpwuid(getuid()) {
                return URL(filePath: String(cString: user.pointee.pw_dir), directoryHint: .isDirectory)
                    .appending(path: "Library/Application Support")
            }
            return try FileManager.default.url(
                for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        }
    }
}
