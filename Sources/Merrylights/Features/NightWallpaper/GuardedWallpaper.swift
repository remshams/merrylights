import Foundation
import MerryCore

/// Lets a second process, the `WallpaperGuard`, swap the wallpaper.
///
/// The guard restores the wallpaper when its standard input closes. macOS closes it when this app ends in any way, so
/// a crash brings the user's wallpaper back too.
final class GuardedWallpaper: WallpaperKeeper {
    private var newest: Process?
    private var input: Pipe?
    private let wallpaper: NightWallpaperExtension

    init(_ wallpaper: NightWallpaperExtension) { self.wallpaper = wallpaper }

    func hold(onFailure: @escaping @MainActor (String) -> Void) {
        let input = Pipe()
        self.input = input
        startGuard(input: input) { [weak self] reason, wasKilled in
            // Nobody restored the wallpaper when someone killed the guard.
            if wasKilled { self?.recover(onFailure: onFailure) }
            onFailure(reason)
        }
    }

    func recover(onFailure: @escaping @MainActor (String) -> Void) {
        guard let files = try? NightWallpaperFiles(for: wallpaper.identifier), files.hasBackup else { return }
        startGuard(input: FileHandle.nullDevice) { reason, _ in onFailure(reason) }
    }

    func release() {
        try? input?.fileHandleForWriting.close()
        input = nil
    }

    /// The extension watches the file. When it can't be written, the wallpaper keeps the look it has.
    func wear(_ look: NightWallpaperLook) {
        try? NightWallpaperFiles(for: wallpaper.identifier).write(look)
    }

    private func startGuard(input: Any, onFailure: @escaping @MainActor (_ reason: String, _ wasKilled: Bool) -> Void) {
        let errors = Pipe()
        let process = Process()
        process.executableURL = Bundle.main.executableURL
        process.arguments = [WallpaperGuard.flag, wallpaper.bundle.path(percentEncoded: false)]
        process.standardInput = input
        process.standardError = errors
        process.terminationHandler = { [weak self] process in
            let wasKilled = process.terminationReason == .uncaughtSignal
            guard wasKilled || process.terminationStatus != 0 else { return }
            let reason = String(decoding: errors.fileHandleForReading.availableData, as: UTF8.self)
            Task { @MainActor in
                // A newer guard first finishes what this one didn't, and reports for itself.
                guard let self, self.newest === process else { return }
                onFailure(reason.isEmpty ? "The night wallpaper stopped." : reason, wasKilled)
            }
        }
        newest = process
        do { try process.run() } catch { onFailure(error.localizedDescription, false) }
    }
}
