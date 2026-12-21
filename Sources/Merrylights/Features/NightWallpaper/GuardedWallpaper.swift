import Foundation
import MerryCore

/// Lets a second process, the `WallpaperGuard`, swap the wallpaper.
///
/// The guard restores the wallpaper when its standard input closes. macOS closes it when this app ends in any way, so
/// a crash brings the user's wallpaper back too.
final class GuardedWallpaper: WallpaperKeeper {
    private var input: Pipe?
    private let wallpaper: NightWallpaperExtension
    private var look: NightWallpaperLook?

    init(_ wallpaper: NightWallpaperExtension) { self.wallpaper = wallpaper }

    func hold(onFailure: @escaping @MainActor (String) -> Void) {
        release()
        let (input, errors) = (Pipe(), Pipe())
        let process = Process()
        process.executableURL = Bundle.main.executableURL
        process.arguments = [WallpaperGuard.flag, wallpaper.bundle.path(percentEncoded: false)]
        process.standardInput = input
        process.standardError = errors
        process.terminationHandler = { [weak self] process in
            guard process.terminationStatus != 0 else { return }
            let reason = String(decoding: errors.fileHandleForReading.availableData, as: UTF8.self)
            Task { @MainActor in
                // After a release nobody waits for this guard any more.
                guard let self, self.input === input else { return }
                self.input = nil
                onFailure(reason.isEmpty ? "The night wallpaper stopped." : reason)
            }
        }
        do {
            try process.run()
            self.input = input
        } catch { onFailure(error.localizedDescription) }
    }

    func release() {
        try? input?.fileHandleForWriting.close()
        input = nil
    }

    /// The extension watches the file. When it can't be written, the wallpaper keeps the look it has.
    func wear(_ look: NightWallpaperLook) {
        guard look != self.look, (try? NightWallpaperFiles(for: wallpaper.identifier).write(look)) != nil else {
            return
        }
        self.look = look
    }
}
