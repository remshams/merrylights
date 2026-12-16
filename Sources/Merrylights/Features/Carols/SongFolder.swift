import Foundation
import MerryCore

/// The folder of MIDI files, the counterpart of the original's Music Files folder.
final class SongFolder: SongFiles {
    enum Failure: LocalizedError {
        case notAFile, tooLarge

        var errorDescription: String? {
            switch self {
            case .notAFile: "It isn't a file."
            case .tooLarge: "It is larger than 5 MB."
            }
        }
    }

    /// Far above any real MIDI file. It keeps a film dropped by mistake from being copied.
    private static let largestFile = 5_000_000

    func names() -> [String] {
        guard let folder = try? AppFolder.music.url() else { return [] }
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))) ?? []
        return names.filter {
            !$0.hasPrefix(".") && ["mid", "midi"].contains(($0 as NSString).pathExtension.lowercased())
        }.sorted()
    }

    func data(named name: String) throws -> Data { try Data(contentsOf: AppFolder.music.url().appending(path: name)) }

    func add(_ source: URL) throws -> String {
        let isScoped = source.startAccessingSecurityScopedResource()
        defer { if isScoped { source.stopAccessingSecurityScopedResource() } }
        // A link reports its own small size, so look at what it points to.
        let file = source.resolvingSymlinksInPath()
        let values = try file.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard values.isRegularFile == true, let size = values.fileSize else { throw Failure.notAFile }
        guard size <= Self.largestFile else { throw Failure.tooLarge }
        let folder = try AppFolder.music.url()
        let base = source.deletingPathExtension().lastPathComponent
        var name = "\(base).mid"
        var copy = 2
        while FileManager.default.fileExists(atPath: folder.appending(path: name).path(percentEncoded: false)) {
            name = "\(base) \(copy).mid"
            copy += 1
        }
        try FileManager.default.copyItem(at: file, to: folder.appending(path: name))
        return name
    }

    func remove(_ name: String) {
        guard let folder = try? AppFolder.music.url() else { return }
        try? FileManager.default.removeItem(at: folder.appending(path: name))
    }
}
