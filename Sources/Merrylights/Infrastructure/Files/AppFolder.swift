import Foundation

/// The app's folders in Application Support.
nonisolated enum AppFolder: String {
    case charms = "Charms"
    case music = "Music"
    case wallpaper = "Wallpaper"

    /// Creates the folder when it is missing. The wallpaper extension runs in a sandbox and may only read, so there it
    /// throws instead.
    func url() throws -> URL {
        let folder = Self.home.appending(
            path: "Library/Application Support/\(parent)/\(rawValue)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// The Mac has one wallpaper, so every copy of the app shares that folder, also an isolated one.
    private var parent: String { self == .wallpaper ? Isolation.sharedFolder : Isolation.folder }

    /// In a sandbox, `FileManager` names the sandbox's own home.
    private static var home: URL {
        guard let user = getpwuid(getuid()) else { return .homeDirectory }
        return URL(filePath: String(cString: user.pointee.pw_dir), directoryHint: .isDirectory)
    }
}
