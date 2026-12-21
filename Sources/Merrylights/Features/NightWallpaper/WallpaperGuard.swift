import Foundation
import MerryCore

/// The process that shows the night wallpaper and restores the user's own. See `GuardedWallpaper`.
///
/// It is the app's own program, started with `flag`, and lives as long as the app that started it. macOS has no public
/// way to choose a wallpaper that isn't a picture, so the guard edits the file in which macOS stores the choice and
/// restarts the agent that reads it.
struct WallpaperGuard {
    static let flag = "--guard-wallpaper"
    private static let attempts = 3

    enum Failure: LocalizedError {
        case notStarted
        case notRestored

        var errorDescription: String? {
            switch self {
            case .notStarted: "macOS didn't start the night wallpaper, so yours is back."
            case .notRestored:
                "macOS didn't take your wallpaper back. Turn the night wallpaper on and off to try again."
            }
        }
    }

    private let wallpaper: NightWallpaperExtension
    private let store: URL
    private let backup: URL

    /// Never returns when the app was started as the guard.
    static func runIfAsked() {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: flag), arguments.count > index + 1,
            let wallpaper = NightWallpaperExtension(at: URL(filePath: arguments[index + 1]))
        else { return }
        // Closing the pipe ends the guard. A signal, for example at logout, must not end it before it restored.
        for number in [SIGTERM, SIGINT, SIGHUP, SIGPIPE] { signal(number, SIG_IGN) }
        do {
            let files = try NightWallpaperFiles(for: wallpaper.identifier)
            // The guard before may still be restoring, or another copy of the app shows its night wallpaper.
            let lock = open(files.lock.path(percentEncoded: false), O_CREAT | O_RDWR, 0o600)
            guard flock(lock, LOCK_EX) == 0 else { throw CocoaError(.fileLocking) }
            // The app may be gone by the time it is this guard's turn.
            guard !isInputClosed else { exit(0) }
            try WallpaperGuard(wallpaper: wallpaper, backup: files.backup).run()
        } catch {
            FileHandle.standardError.write(Data(error.localizedDescription.utf8))
            exit(1)
        }
        exit(0)
    }

    private static var isInputClosed: Bool {
        var input = pollfd(fd: STDIN_FILENO, events: Int16(POLLIN), revents: 0)
        return poll(&input, 1, 0) > 0
    }

    private init(wallpaper: NightWallpaperExtension, backup: URL) {
        self.wallpaper = wallpaper
        store = URL.libraryDirectory.appending(path: "Application Support/com.apple.wallpaper/Store/Index.plist")
        self.backup = backup
    }

    private func run() throws {
        do { try show() } catch {
            try restore()
            throw error
        }
        _ = try? FileHandle.standardInput.readToEnd()
        try restore()
    }

    private func show() throws {
        // After a power cut the night wallpaper is still there. The backup then knows the user's own.
        try restore()
        let own = try choices(in: store)
        try own.data().write(to: backup, options: .atomic)
        try run("/usr/bin/pluginkit", "-a", wallpaper.bundle.path(percentEncoded: false))
        try own.showing(wallpaper.identifier, at: .now).data().write(to: store, options: .atomic)
        // Now and then the agent doesn't reach the extension after a restart, and it doesn't try again by itself.
        for _ in 0..<Self.attempts {
            try restartAgent()
            if try waitForExtension() { return }
        }
        throw Failure.notStarted
    }

    private func restore() throws {
        guard let own = try? choices(in: backup) else { return }
        for _ in 0..<Self.attempts {
            let current = try choices(in: store)
            // Someone who chose the night wallpaper in System Settings keeps it.
            guard current.shows(wallpaper.identifier), !own.shows(wallpaper.identifier) else {
                try FileManager.default.removeItem(at: backup)
                return
            }
            try current.restoring(own, insteadOf: wallpaper.identifier).data().write(to: store, options: .atomic)
            try restartAgent()
            // An agent that was just writing can put its old choices back, so look again.
            Thread.sleep(forTimeInterval: 1)
        }
        throw Failure.notRestored
    }

    private func choices(in file: URL) throws -> WallpaperChoices { try WallpaperChoices(Data(contentsOf: file)) }

    /// macOS starts the agent again at once. It gets no chance to save the choices it has in memory.
    private func restartAgent() throws { try run("/usr/bin/killall", "-KILL", "-u", NSUserName(), "WallpaperAgent") }

    private func waitForExtension() throws -> Bool {
        let program = wallpaper.bundle.appending(path: "Contents/MacOS").path(percentEncoded: false)
        for _ in 0..<30 {
            Thread.sleep(forTimeInterval: 0.2)
            if try run("/usr/bin/pgrep", "-U", "\(getuid())", "-f", "^\(program)") == 0 { return true }
        }
        return false
    }

    @discardableResult
    private func run(_ program: String, _ arguments: String...) throws -> Int32 {
        let process = Process()
        process.executableURL = URL(filePath: program)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus
    }
}
