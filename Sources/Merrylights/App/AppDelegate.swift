import AppKit
import MerryCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let hasLaunchedKey = "hasLaunched"

    let runtime: HolidayRuntime = {
        let pictures = CharmPictureFiles()
        return HolidayRuntime(
            preferences: UserDefaultsPreferences(), pictures: pictures, picture: pictures.picture, songs: SongFolder(),
            player: SpeakerPlayer(), wallpaper: NightWallpaperExtension().flatMap { try? SwappedWallpaper($0) })
    }()

    private var quitSignal: (any DispatchSourceSignal)?

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
            if Snapshots.renderIfAsked() { return }
            // Tests run inside the app and bring their own scenes.
            if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return }
        #endif
        runtime.start()
        quitOnSignal()
        // The app has no Dock icon, so a new user gets the window once to see that something started.
        if !Isolation.defaults.bool(forKey: Self.hasLaunchedKey) {
            Isolation.defaults.set(true, forKey: Self.hasLaunchedKey)
            runtime.showWindow()
        }
    }

    /// Quitting waits until the user's wallpaper is back. That takes a second, or a few when macOS writes its old choices
    /// back (`WallpaperSwap.attempts`). Blocking here is on purpose: AppKit delivers no clicks meanwhile, so the user
    /// can't turn the night on again, and it ignores a second quit. Work on the main queue still runs.
    func applicationWillTerminate(_ notification: Notification) { runtime.nightWallpaper.stop() }

    /// Makes `kill`, which scripts use, a normal quit.
    private func quitOnSignal() {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { NSApp.terminate(nil) }
        source.resume()
        quitSignal = source
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Opening the app again, for example from Spotlight, brings up the window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        runtime.showWindow()
        return false
    }
}
