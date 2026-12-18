import Foundation

/// The app's folders in Application Support.
enum AppFolder: String {
    case charms = "Charms"
    case music = "Music"

    /// Creates the folder when it is missing.
    func url() throws -> URL {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let folder = support.appending(path: "\(Isolation.folder)/\(rawValue)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}
