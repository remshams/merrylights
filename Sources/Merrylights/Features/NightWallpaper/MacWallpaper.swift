import Foundation
import MerryCore
import Synchronization
import notify

/// The wallpaper of this Mac.
///
/// macOS has no public way to choose a wallpaper that isn't a picture, so this edits the file in which macOS stores the
/// choices and restarts the agent that reads it.
nonisolated final class MacWallpaper: WallpaperSystem, Sendable {
    private static let store = URL.libraryDirectory.appending(
        path: "Application Support/com.apple.wallpaper/Store/Index.plist")

    private let wallpaper: NightWallpaperExtension
    private let files: NightWallpaperFiles
    /// Tells whether the extension sent `NightWallpaperFiles.shownSignal` since the last look.
    private let signal: Int32
    private let wanted = Atomic(false)
    /// The open lock file, or -1 when it couldn't be opened.
    private let lock: Int32

    init(_ wallpaper: NightWallpaperExtension, files: NightWallpaperFiles) {
        self.wallpaper = wallpaper
        self.files = files
        lock = open(files.lock.path(percentEncoded: false), O_CREAT | O_RDWR | O_CLOEXEC, 0o600)
        var signal = NOTIFY_TOKEN_INVALID
        notify_register_check(files.shownSignal, &signal)
        self.signal = signal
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

    func readBackup() throws -> Data? {
        guard FileManager.default.fileExists(atPath: files.backup.path(percentEncoded: false)) else { return nil }
        return try Data(contentsOf: files.backup)
    }
    func writeBackup(_ data: Data) throws { try data.write(to: files.backup, options: .atomic) }
    func removeBackup() throws { try FileManager.default.removeItem(at: files.backup) }

    var isNightShown: Bool {
        var isSent: Int32 = 0
        return notify_check(signal, &isSent) == NOTIFY_STATUS_OK && isSent != 0
    }

    /// False from the moment the user turns the night off or quits, even while a swap still waits for it.
    var isNightWanted: Bool {
        get { wanted.load(ordering: .relaxed) }
        set { wanted.store(newValue, ordering: .relaxed) }
    }

    /// macOS drops the lock of an app that crashes. Without a lock file this copy works without the lock, because the
    /// user's wallpaper matters more than a second copy, which is rare.
    func takeLock() -> Bool { lock < 0 || flock(lock, LOCK_EX | LOCK_NB) == 0 }
    func dropLock() { flock(lock, LOCK_UN) }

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
