import AppKit
import XCTest
import notify

/// The night wallpaper replaces the wallpaper of the Mac the tests run on. It brings it back even when it fails.
final class NightWallpaperTests: EndToEndTestCase {
    /// The bundle identifier of the wallpaper extension in the tested build.
    private static let provider = "\(tested).wallpaper"
    private static let tested = "dev.remshams.merrylights.e2e"

    /// The user's own wallpaper comes back when they turn the night off or quit, and after a crash with the next launch.
    /// The switch stays on for that launch.
    @MainActor func testTheOwnWallpaperComesBack() throws {
        let own = try wallpapers()
        XCTAssertFalse(isNight(own), "The night wallpaper was there before the test")
        let name = UUID().uuidString
        addTeardownBlock { @MainActor in
            guard try self.wallpapers() != own else { return }
            _ = self.launch()
            self.expectBack(own, after: "a failed test")
        }
        var app = launch(name)
        try nightSwitch(of: app).click()
        expectNight("No night wallpaper")

        // A crash gives the app no chance to clean up.
        XCTAssertEqual(kill(try processOfTheApp(), SIGKILL), 0, "The app couldn't be killed")
        XCTAssertTrue(isNight(try wallpapers()), "The night went with the app, so the next launch has nothing to fix")

        // Another copy finds it at launch, although its own switch is off.
        app = launch()
        expectBack(own, after: "a crash and the next launch")
        app.terminate()

        app = launch(name)
        XCTAssertTrue(isOn(try nightSwitch(of: app)), "The switch didn't stay on")
        expectNight("No night wallpaper after a relaunch")
        XCTAssertTrue(isOn(try nightSwitch(of: app, opening: false)), "The wallpaper failed, and the switch went off")
        try nightSwitch(of: app, opening: false).click()
        expectBack(own, after: "turning it off")

        try nightSwitch(of: app, opening: false).click()
        expectNight("It didn't come on again")
        app.dialogs.buttons["Quit"].click()
        XCTAssertTrue(app.wait(for: .notRunning, timeout: Self.patience), "The app didn't quit")
        XCTAssertEqual(try wallpapers(), own, "The app quit before the own wallpaper was back")

        app = launch(name)
        expectNight("No night wallpaper after quitting")
        XCTAssertEqual(kill(try processOfTheApp(), SIGTERM), 0, "The app got no signal")
        XCTAssertTrue(app.wait(for: .notRunning, timeout: Self.patience), "The signal didn't quit the app")
        XCTAssertEqual(try wallpapers(), own, "The signal ended the app before the own wallpaper was back")
    }

    private func processOfTheApp() throws -> pid_t {
        try XCTUnwrap(NSRunningApplication.runningApplications(withBundleIdentifier: Self.tested).first)
            .processIdentifier
    }

    @MainActor private func nightSwitch(of app: XCUIApplication, opening: Bool = true) throws -> XCUIElement {
        if opening { _ = openPanel(of: app) }
        var toggle: XCUIElement?
        _ = eventually {
            toggle = self.formSwitch("Night wallpaper", in: app)
            return toggle != nil
        }
        return try XCTUnwrap(toggle, "The panel has no Night wallpaper switch")
    }

    /// Waits until macOS has the choice and the extension says that macOS asked it for the picture.
    private func expectNight(_ message: String) {
        var isShown = false
        XCTAssertTrue(
            eventually {
                isShown = isShown || self.hasSignal
                return isShown && (try? self.isNight(self.wallpapers())) == true
            }, message)
    }

    /// The signal of the extension, `NightWallpaperFiles.shownSignal`.
    private var signal: Int32 = NOTIFY_TOKEN_INVALID
    private var hasSignal: Bool {
        var isSent: Int32 = 0
        return notify_check(signal, &isSent) == NOTIFY_STATUS_OK && isSent != 0
    }

    override func setUp() {
        super.setUp()
        notify_register_check("\(Self.provider).shown", &signal)
        // The first look is always true.
        _ = hasSignal
    }

    private func expectBack(_ own: NSDictionary, after end: String) {
        // What the extension sent until now is about the night that ends here.
        _ = hasSignal
        XCTAssertTrue(eventually { (try? self.wallpapers()) == own }, "The own wallpaper didn't come back after \(end)")
    }

    private func isNight(_ wallpapers: NSDictionary) -> Bool { "\(wallpapers)".contains(Self.provider) }

    /// What macOS stores about the wallpaper of every space and display, without the times it was last shown.
    private func wallpapers() throws -> NSDictionary {
        // The tests run in a sandbox, whose home is another folder.
        let home = String(cString: try XCTUnwrap(getpwuid(getuid())).pointee.pw_dir)
        let file = URL(filePath: home).appending(
            path: "Library/Application Support/com.apple.wallpaper/Store/Index.plist")
        let list = try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil)
        return try XCTUnwrap(withoutUse(list) as? NSDictionary)
    }

    private func withoutUse(_ value: Any) -> Any {
        if let list = value as? [Any] { return list.map(withoutUse) }
        guard let section = value as? [String: Any] else { return value }
        return section.filter { $0.key != "LastUse" }.mapValues(withoutUse) as NSDictionary
    }
}
