import AppKit
import XCTest

/// The night wallpaper replaces the wallpaper of the Mac the tests run on, so this is also what brings it back.
final class NightWallpaperTests: EndToEndTestCase {
    /// The bundle identifier of the wallpaper extension in the tested build.
    private static let provider = "dev.remshams.merrylights.e2e.wallpaper"

    /// Whatever ends the app, the user's own wallpaper comes back. The switch stays on for the next launch.
    @MainActor func testTheOwnWallpaperComesBackHoweverTheAppEnds() throws {
        let own = try wallpapers()
        XCTAssertFalse(isNight(own), "The night wallpaper was there before the test")
        let name = UUID().uuidString
        var app = launch(name)
        try nightSwitch(of: app).click()
        XCTAssertTrue(eventually { (try? self.isNight(self.wallpapers())) == true }, "No night wallpaper")

        // A crash gives the app no chance to clean up.
        let process = try XCTUnwrap(NSRunningApplication.runningApplications(withBundleIdentifier: tested).first)
        XCTAssertEqual(kill(process.processIdentifier, SIGKILL), 0, "The app couldn't be killed")
        expectBack(own, after: "a crash")

        app = launch(name)
        XCTAssertTrue(isOn(try nightSwitch(of: app)), "The switch didn't stay on")
        XCTAssertTrue(
            eventually { (try? self.isNight(self.wallpapers())) == true }, "No night wallpaper after a relaunch")
        XCTAssertTrue(isOn(try nightSwitch(of: app, opening: false)), "The wallpaper failed, and the switch went off")
        try nightSwitch(of: app, opening: false).click()
        expectBack(own, after: "turning it off")

        try nightSwitch(of: app, opening: false).click()
        XCTAssertTrue(eventually { (try? self.isNight(self.wallpapers())) == true }, "It didn't come on again")
        app.dialogs.buttons["Quit"].click()
        expectBack(own, after: "quitting")
    }

    private let tested = "dev.remshams.merrylights.e2e"

    @MainActor private func nightSwitch(of app: XCUIApplication, opening: Bool = true) throws -> XCUIElement {
        if opening { _ = openPanel(of: app) }
        var toggle: XCUIElement?
        _ = eventually {
            toggle = self.formSwitch("Night wallpaper", in: app)
            return toggle != nil
        }
        return try XCTUnwrap(toggle, "The panel has no Night wallpaper switch")
    }

    private func expectBack(_ own: NSDictionary, after end: String) {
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
