import XCTest

/// What the app keeps from one launch to the next.
final class LaunchTests: EndToEndTestCase {
    /// The app has no Dock icon, so a new user gets the window once to see that something started.
    @MainActor func testOnlyTheFirstLaunchShowsTheWindow() {
        let name = UUID().uuidString
        var app = launch(name, isFirstLaunch: true)
        XCTAssertTrue(
            app.windows["Merrylights"].waitForExistence(timeout: Self.patience), "The first launch showed no window")
        app.terminate()
        app = launch(name, isFirstLaunch: true)
        // The app opens its window while it starts, so before it can take the click that opens the panel.
        _ = openPanel(of: app)
        XCTAssertFalse(app.windows["Merrylights"].exists, "The second launch showed the window again")
    }

    @MainActor func testSettingsSurviveARelaunch() {
        let name = UUID().uuidString
        var app = launch(name)
        var panel = openPanel(of: app)
        panel.checkBoxes["Snow"].click()
        XCTAssertTrue(eventually { panel.checkBoxes["Snow"].value as? String == "Off" }, "The snow stayed on")
        panel.popUpButtons.firstMatch.click()
        app.menuItems["Chase"].click()
        XCTAssertTrue(eventually { panel.popUpButtons.firstMatch.value as? String == "Chase" }, "Chase wasn't picked")
        app.terminate()

        app = launch(name)
        panel = openPanel(of: app)
        XCTAssertEqual(panel.checkBoxes["Snow"].value as? String, "Off", "The snow came back on")
        XCTAssertEqual(panel.popUpButtons.firstMatch.value as? String, "Chase", "The flashing pattern was forgotten")
    }

    /// Losing the Christmas garland over New Year would be the worst that can happen to it.
    @MainActor func testEachOccasionKeepsItsGarland() {
        let name = UUID().uuidString
        hang("Candy Lane", over: "Classic '95", named: name, on: .christmas)
        hang("Lucky charms", over: "Midnight", named: name, on: .newYear)
        hang("Gingerbread bakery", over: "Candy Lane", named: name, on: .christmas)
        hang("Midnight", over: "Lucky charms", named: name, on: .newYear)
    }

    /// Launches the app on an occasion, checks which ready-made garland hangs, and hangs another one.
    @MainActor private func hang(_ new: String, over old: String, named name: String, on occasion: Occasion) {
        let app = launch(name, occasion: occasion)
        let window = openWindow(of: app)
        let before = control("Hang the \(old) garland", in: window)
        XCTAssertTrue(eventually { before.isSelected }, "\(old) doesn't hang for \(occasion)")
        let after = control("Hang the \(new) garland", in: window)
        after.click()
        XCTAssertTrue(eventually { after.isSelected }, "\(new) didn't go up for \(occasion)")
        app.terminate()
    }
}
