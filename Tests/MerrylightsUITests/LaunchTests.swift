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
        RunLoop.current.run(until: Date.now.addingTimeInterval(3))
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
}
