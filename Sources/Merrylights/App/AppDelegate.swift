import AppKit
import MerryCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let hasLaunchedKey = "hasLaunched"

    let runtime: HolidayRuntime = {
        let pictures = CharmPictureFiles()
        return HolidayRuntime(
            preferences: UserDefaultsPreferences(), pictures: pictures, picture: pictures.picture, songs: SongFolder(),
            player: SpeakerPlayer(), wallpaper: NightWallpaperExtension.embedded.map { GuardedWallpaper($0) })
    }()

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
            if Snapshots.renderIfAsked() { return }
            // Tests run inside the app and bring their own scenes.
            if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return }
        #endif
        runtime.start()
        // The app has no Dock icon, so a new user gets the window once to see that something started.
        if !Isolation.defaults.bool(forKey: Self.hasLaunchedKey) {
            Isolation.defaults.set(true, forKey: Self.hasLaunchedKey)
            runtime.showWindow()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Opening the app again, for example from Spotlight, brings up the window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        runtime.showWindow()
        return false
    }
}
