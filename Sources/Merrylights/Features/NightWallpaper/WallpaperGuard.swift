import Foundation
import MerryCore

/// The process that shows the night wallpaper and restores the user's own. See `GuardedWallpaper`.
///
/// It is the app's own program, started with `flag`, and lives as long as the app that started it.
enum WallpaperGuard {
    static let flag = "--guard-wallpaper"

    /// Never returns when the app was started as the guard.
    static func runIfAsked() {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: flag) else { return }
        // Without its extension it must not go on as a second copy of the app.
        guard arguments.count > index + 1,
            let wallpaper = NightWallpaperExtension(at: URL(filePath: arguments[index + 1]))
        else { exit(1) }
        // Closing the pipe ends the guard. A signal, for example at logout, must not end it before it restored.
        for number in [SIGTERM, SIGINT, SIGHUP, SIGPIPE] { signal(number, SIG_IGN) }
        do { try run(wallpaper) } catch {
            // The app that would read it may be gone.
            try? FileHandle.standardError.write(contentsOf: Data(error.localizedDescription.utf8))
            exit(1)
        }
        exit(0)
    }

    private static func run(_ wallpaper: NightWallpaperExtension) throws {
        let files = try NightWallpaperFiles(for: wallpaper.identifier)
        // The guard before may still be restoring, or another copy of the app shows its night wallpaper.
        let lock = open(files.lock.path(percentEncoded: false), O_CREAT | O_RDWR, 0o600)
        guard flock(lock, LOCK_EX) == 0 else { throw CocoaError(.fileLocking) }
        let system = MacWallpaper(wallpaper, files: files)
        let swap = WallpaperSwap(system: system, provider: wallpaper.identifier)
        // The app may be gone by the time it is this guard's turn, or it only wants what an earlier guard left undone.
        if !system.isAppDone {
            try swap.show()
            _ = try? FileHandle.standardInput.readToEnd()
        }
        try swap.restore()
    }
}
