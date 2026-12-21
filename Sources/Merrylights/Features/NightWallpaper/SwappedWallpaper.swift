import Foundation
import MerryCore

/// Swaps the user's wallpaper for the night and back.
///
/// It works on a queue of its own, one swap after the other, because macOS takes seconds.
final class SwappedWallpaper: WallpaperKeeper {
    private let queue = DispatchQueue(label: "Night wallpaper")
    private let provider: String
    private let files: NightWallpaperFiles
    private let mac: MacWallpaper
    /// Counts the requests. Only the newest one reports a failure, because each one finishes what the last one didn't.
    private var newest = 0

    init(_ wallpaper: NightWallpaperExtension) throws {
        provider = wallpaper.identifier
        files = try NightWallpaperFiles(for: provider)
        mac = MacWallpaper(wallpaper, files: files)
    }

    func hold(onFailure: @escaping @MainActor (String) -> Void) {
        mac.isNightWanted = true
        run(onFailure) { try $0.show() }
    }

    func release(onFailure: @escaping @MainActor (String) -> Void) {
        mac.isNightWanted = false
        run(onFailure) { try $0.restore() }
    }

    func releaseAndWait() {
        mac.isNightWanted = false
        // A request that is still running may fail meanwhile. Its report would turn the switch off for the next launch.
        newest += 1
        // When it fails, the next launch tries again.
        queue.sync { try? WallpaperSwap(system: mac, provider: provider).restore() }
    }

    /// The extension watches the file. When it can't be written, the wallpaper keeps the look it has.
    func wear(_ look: NightWallpaperLook) { try? files.write(look) }

    private func run(
        _ onFailure: @escaping @MainActor (String) -> Void, _ work: @escaping @Sendable (WallpaperSwap) throws -> Void
    ) {
        newest += 1
        queue.async { [mac, provider, newest] in
            do { try work(WallpaperSwap(system: mac, provider: provider)) } catch {
                let problem = error.localizedDescription
                DispatchQueue.main.async { if newest == self.newest { onFailure(problem) } }
            }
        }
    }
}
