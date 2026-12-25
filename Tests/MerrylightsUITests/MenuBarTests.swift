import AppKit
import XCTest

/// The app as it starts: an icon in the menu bar, the decorations on the screen and the panel behind the icon.
final class MenuBarTests: EndToEndTestCase {
    /// It runs all day on top of other work, so starting it must leave the user where they were.
    @MainActor func testItStartsWithoutTakingTheFocus() {
        activateFinder()
        let app = launch()
        XCTAssertNotNil(overlay(of: app), "No decorations on the screen")
        // fixed-wait: the focus could move a moment after the icon shows up, and nothing says when that is over
        RunLoop.current.run(until: Date.now.addingTimeInterval(2))
        XCTAssertEqual(frontmostApp, Self.finder, "Starting the app took the focus")
    }

    @MainActor func testThePanelHasItsControls() {
        let panel = openPanel(of: launch())
        for name in ["Lights", "Snow", "Music"] {
            XCTAssertTrue(panel.checkBoxes[name].exists, "The panel has no \(name) switch")
        }
        for name in ["Surprise me", "Workshop…", "Night show", "Quit"] {
            XCTAssertTrue(panel.buttons[name].exists, "The panel has no \(name) button")
        }
        XCTAssertTrue(panel.staticTexts["Flashing"].exists, "The panel has no Flashing label")
        XCTAssertTrue(panel.popUpButtons.firstMatch.exists, "The panel has no Flashing picker")
    }

    /// The panel floats above the window, so it would cover what the user wants to click there. After it closed, one
    /// click on the icon opens it again.
    @MainActor func testThePanelClosesWhenItOpensTheWindow() {
        let app = launch()
        _ = openWindow(of: app)
        XCTAssertTrue(eventually { !self.hasPanel(app) }, "The panel stayed open on top of the window")
        _ = openPanel(of: app)
    }

    /// The show covers the panel, which would still be there when the show ends.
    @MainActor func testThePanelClosesForTheNightShow() {
        let app = launch()
        openPanel(of: app).buttons["Night show"].click()
        // The show covers the menu bar too, and the decorations don't.
        let screen = NSScreen.screens.first?.frame.size
        XCTAssertTrue(
            eventually { app.dialogs.allElementsBoundByIndex.contains { $0.frame.size == screen } },
            "The night show didn't start")
        XCTAssertTrue(eventually { !self.hasPanel(app) }, "The panel stayed open behind the night show")
    }

    /// The garland shows up on the screen, and the Lights switch in the panel takes it away.
    @MainActor func testTheLightsSwitchTakesTheGarlandAway() throws {
        let app = launch()
        let panel = openPanel(of: app)
        // Snowflakes over a colorful wallpaper would count as changes too.
        panel.checkBoxes["Snow"].click()
        let lights = panel.checkBoxes["Lights"]
        XCTAssertEqual(lights.value as? String, "On")
        // fixed-wait: only a picture shows that the charms are on and the last flakes are gone
        RunLoop.current.run(until: Date.now.addingTimeInterval(4))
        let lit = try screenshot("Lights on")
        lights.click()
        XCTAssertTrue(eventually { lights.value as? String == "Off" }, "The switch stayed on")
        // fixed-wait: only a picture shows that the garland is gone
        RunLoop.current.run(until: Date.now.addingTimeInterval(1))
        let dark = try screenshot("Lights off")
        // fixed-wait: gives the rest of the screen the same time to change as between the first two pictures
        RunLoop.current.run(until: Date.now.addingTimeInterval(1))
        let stillDark = try screenshot("Lights still off")
        // The edges of the screen, without the panel, which shows charms of its own.
        let area = try XCTUnwrap(overlay(of: app), "No decorations on the screen").frame
        let panelFrame = panel.frame
        let edges = [
            CGRect(x: area.minX, y: area.minY, width: area.width, height: Self.rowDepth),
            CGRect(x: area.minX, y: area.minY, width: Self.sideDepth, height: area.height),
            CGRect(x: area.maxX - Self.sideDepth, y: area.minY, width: Self.sideDepth, height: area.height),
            CGRect(x: area.minX, y: area.maxY - Self.rowDepth, width: area.width, height: Self.rowDepth),
        ]
        func changes(_ after: Screenshot, _ before: Screenshot) -> Int {
            edges.flatMap { after.colorfulChanges(from: before, in: $0) }.count { !panelFrame.contains($0) }
        }
        let garland = changes(lit, dark)
        // What changes on the screen without the garland, such as another app's window.
        let noise = changes(stillDark, dark)
        // The garland changes thousands of points. A screen without it changes a few.
        XCTAssertGreaterThan(
            garland, max(Self.fewestGarlandPoints, 3 * noise),
            "The garland wasn't on the screen, or the switch didn't take it away. \(noise) points changed without it.")
    }

    /// Fewer than half the points that the classic garland changes around a screen of 1920 by 1080 points.
    private static let fewestGarlandPoints = 2000
}
