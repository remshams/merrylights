import Foundation
import MerryCore
import notify

/// The wallpaper of this Mac.
///
/// macOS has no public way to choose a wallpaper that isn't a picture, so this edits the file in which macOS stores the
/// choices and restarts the agent that reads it.
final class MacWallpaper: WallpaperSystem {
    private static let store = URL.libraryDirectory.appending(
        path: "Application Support/com.apple.wallpaper/Store/Index.plist")

    private let wallpaper: NightWallpaperExtension
    private let files: NightWallpaperFiles
    /// Tells whether the extension sent `NightWallpaperFiles.shownSignal` since the last look.
    private var signal: Int32 = NOTIFY_TOKEN_INVALID

    init(_ wallpaper: NightWallpaperExtension, files: NightWallpaperFiles) {
        self.wallpaper = wallpaper
        self.files = files
        notify_register_check(files.shownSignal, &signal)
    }

    func readChoices() throws -> Data { try Data(contentsOf: Self.store) }

    func useChoices(_ data: Data) throws {
        // macOS has to know the extension before a choice can name it.
        try run("/usr/bin/pluginkit", "-a", wallpaper.bundle.path(percentEncoded: false))
        try data.write(to: Self.store, options: .atomic)
        // Forgets what the extension showed before.
        _ = isNightShown
        // macOS starts the agent again at once. It gets no chance to save the choices it has in memory.
        // An exit status that isn't 0 means that no agent runs. The next one reads the new file.
        try run("/usr/bin/killall", "-KILL", "-u", NSUserName(), "WallpaperAgent")
    }

    func readBackup() throws -> Data? { files.hasBackup ? try Data(contentsOf: files.backup) : nil }
    func writeBackup(_ data: Data) throws { try data.write(to: files.backup, options: .atomic) }
    func removeBackup() throws { try FileManager.default.removeItem(at: files.backup) }

    var isNightShown: Bool {
        var isSent: Int32 = 0
        return notify_check(signal, &isSent) == NOTIFY_STATUS_OK && isSent != 0
    }

    /// The app closes the pipe to this process when it wants the user's wallpaper back, and macOS does when it ends.
    var isAppDone: Bool {
        var input = pollfd(fd: STDIN_FILENO, events: Int16(POLLIN), revents: 0)
        return poll(&input, 1, 0) > 0
    }

    func wait(seconds: Double) { Thread.sleep(forTimeInterval: seconds) }

    private func run(_ program: String, _ arguments: String...) throws {
        let process = Process()
        process.executableURL = URL(filePath: program)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
    }
}
