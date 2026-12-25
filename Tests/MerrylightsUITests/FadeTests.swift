import AppKit
import XCTest

/// The two ways the garland makes room: the side under the pointer fades, and the fade shortcut fades every side.
/// `GarlandSceneTests` check how far each fade goes. These check that the running app does it on the screen.
final class FadeTests: EndToEndTestCase {
    /// The shortcut a new user has, as the Lights page shows it.
    private static let defaultShortcut = "⌃⌥⌘G"
    /// What the Lights page says while a double tap keeps the garland faded.
    private static let lockedCaption =
        "The garland stays faded until you press these keys again. Click to record others."
    /// What the Lights page says while nothing keeps the garland faded.
    private static let unlockedCaption =
        "While you hold these keys, every charm on every screen turns see-through. Tap them twice to keep it that way "
        + "until the next press. Click to record others."
    /// What the menu bar icon says while a double tap keeps the garland faded, so the user can tell why it is faint.
    private static let lockedIcon = "Merrylights, garland faded"

    /// A double tap keeps every side faded, and the next press brings the garland back.
    @MainActor func testADoubleTapOfTheShortcutFadesEverySide() throws {
        let app = launch()
        let screen = try garlandScreen(of: app)
        let lit = try screenshot("Garland")

        // The page says when the fade is locked, which tells a missed double tap from one that didn't fade. The window
        // goes before the picture, because another test may have zoomed it over the edges.
        let window = openLightsPage(of: app)
        doubleTap("g", [.control, .option, .command], in: window, of: app)
        let icon = app.statusItems.firstMatch
        XCTAssertTrue(eventually { icon.title == Self.lockedIcon }, "The menu bar icon doesn't say the fade is locked")
        window.buttons["_XCUI:CloseWindow"].click()
        XCTAssertTrue(eventually { !window.exists }, "The window stayed open")
        // The close button is near the top, whose charms would fade for the pointer.
        try movePointerToTheMiddle(of: app, wait: 1)
        let faded = try screenshot("Garland faded by the shortcut")

        // The hot key reaches the app from any other app.
        activateFinder()
        XCUIApplication(bundleIdentifier: Self.finder).typeKey("g", modifierFlags: [.control, .option, .command])
        XCTAssertTrue(eventually { icon.title == "Merrylights" }, "The menu bar icon still says the fade is locked")
        // fixed-wait: only a picture shows the fade, and nothing says when it ends
        RunLoop.current.run(until: Date.now.addingTimeInterval(1))
        let back = try screenshot("Garland back after the next press")

        for side in Side.allCases {
            let shown = screen.changes(lit, on: side)
            XCTAssertGreaterThan(shown, Self.fewestPointsOnASide, "No garland on the \(side) to fade")
            XCTAssertLessThan(
                screen.changes(faded, on: side), shown / Self.fadedShare, "The shortcut didn't fade the \(side)")
            XCTAssertGreaterThan(
                screen.changes(back, on: side), shown / 2, "The \(side) didn't come back after the next press")
        }
    }

    /// The side under the pointer fades while the others stay, and it comes back after the pointer leaves.
    @MainActor func testThePointerFadesTheSideItIsOver() throws {
        let app = launch()
        let screen = try garlandScreen(of: app)
        let overlay = try XCTUnwrap(overlay(of: app), "No decorations on the screen")
        let lit = try screenshot("Garland with the pointer in the middle")

        // A third of a charm below the top edge of the decorations, and away from the panel at the right.
        overlay.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0)).withOffset(CGVector(dx: 0, dy: 15)).hover()
        // fixed-wait: only a picture shows the fade, and nothing says when it ends
        RunLoop.current.run(until: Date.now.addingTimeInterval(1.5))
        let overTop = try screenshot("Garland with the pointer over the top")

        try movePointerToTheMiddle(of: app, wait: 2)
        let back = try screenshot("Garland after the pointer left the top")

        let top = screen.changes(lit, on: .top)
        XCTAssertGreaterThan(top, Self.fewestPointsOnASide, "No garland on the top to fade")
        XCTAssertLessThan(screen.changes(overTop, on: .top), top / Self.fadedShare, "The top didn't fade")
        for side in [Side.bottom, .left, .right] {
            XCTAssertGreaterThan(
                screen.changes(overTop, on: side), screen.changes(lit, on: side) / 2,
                "The \(side) faded with the pointer over the top")
        }
        XCTAssertGreaterThan(screen.changes(back, on: .top), top / 2, "The top didn't come back")
    }

    /// New keys replace the old ones and lock the fade with a double tap at once. After a relaunch they are still
    /// there, and the fade isn't locked.
    @MainActor func testRecordedKeysLockTheFadeAndSurviveARelaunch() {
        let name = UUID().uuidString
        var app = launch(name)
        var window = openLightsPage(of: app)
        let recorder = window.buttons[Self.defaultShortcut]
        XCTAssertTrue(recorder.waitForExistence(timeout: Self.patience), "No button with the default shortcut")
        recorder.click()
        XCTAssertTrue(
            window.buttons["Press the keys…"].waitForExistence(timeout: Self.patience), "Recording didn't start")
        window.typeKey("k", modifierFlags: [.control, .option])
        XCTAssertTrue(window.buttons["⌃⌥K"].waitForExistence(timeout: Self.patience), "The new keys weren't recorded")

        doubleTap("k", [.control, .option], in: window, of: app)
        app.terminate()

        app = launch(name)
        window = openLightsPage(of: app)
        XCTAssertTrue(
            window.buttons["⌃⌥K"].waitForExistence(timeout: Self.patience), "The recorded keys were forgotten")
        XCTAssertTrue(
            control(Self.unlockedCaption, in: window).waitForExistence(timeout: Self.patience),
            "The fade stayed locked after a relaunch")
    }

    /// Holding the slider still shows the garland with the lights off, and letting go takes it away again.
    @MainActor func testHoldingTheOpacityShowsTheGarlandWhileTheLightsAreOff() throws {
        let app = launch()
        let garland = try garlandScreen(of: app)
        let window = openLightsPage(of: app)
        try XCTUnwrap(formSwitch("Show the garland", in: window), "No switch for the garland").click()
        // fixed-wait: only a picture shows that the garland is gone
        RunLoop.current.run(until: Date.now.addingTimeInterval(1))
        let slider = try XCTUnwrap(window.sliders.allElementsBoundByIndex.last, "No slider")
        // The window may cover the edges, so it belongs in the picture without the garland. On a small screen the slider
        // lies where the bottom charms hang, and its color moves with it.
        let screen = GarlandScreen(area: garland.area, dark: try screenshot("Lights off"), ignored: slider.frame)

        let start = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
        let end = start.withOffset(CGVector(dx: slider.frame.width * 0.75, dy: 0))
        // The drag blocks this thread until it lets go, so another one takes the picture. The pointer has rested for
        // longer than `GarlandStore.fadePreview` by then.
        let held = PictureLater(after: Self.holdSeconds)
        start.click(forDuration: 0.2, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: Self.holdSeconds + 1)
        // fixed-wait: the preview goes on for `GarlandStore.fadePreview`, which is shorter
        RunLoop.current.run(until: Date.now.addingTimeInterval(3))
        let after = try screenshot("Slider released with the lights off")
        let shown = try keep(
            XCTUnwrap(held.picture(), "No picture while the slider was held"), as: "Slider held with the lights off")
        for side in [Side.bottom, .left, .right] {
            XCTAssertGreaterThan(
                screen.changes(shown, on: side), Self.fewestPointsOnASide, "The \(side) didn't show for the preview")
            XCTAssertLessThan(
                screen.changes(after, on: side), Self.fewestPointsOnASide, "The \(side) stayed after the preview")
        }
    }

    /// Takes a picture of the screen from another thread after some seconds. XCTest wants that on the main thread, which
    /// a drag blocks until it ends, so the compiler warns. It works, and nothing else here can look during a drag.
    private final class PictureLater: @unchecked Sendable {
        private let isDone = DispatchSemaphore(value: 0)
        private var shot: XCUIScreenshot?

        init(after seconds: TimeInterval) {
            Thread.detachNewThread {
                // fixed-wait: the picture belongs in the middle of a drag, which blocks the main thread
                Thread.sleep(forTimeInterval: seconds)
                self.shot = XCUIScreen.main.screenshot()
                self.isDone.signal()
            }
        }

        @MainActor func picture() -> XCUIScreenshot? {
            isDone.wait(timeout: .now() + EndToEndTestCase.patience) == .success ? shot : nil
        }
    }

    /// Taps the keys twice and waits until the Lights page in `window` says the fade is locked. XCUITest can't send both
    /// taps at once, and on a busy Mac the gap can be longer than `FadeSwitch.doubleTap`. So a slow pair gets another try
    /// after a pause that a double tap can't span. The keys go to `app`, because for a window XCUITest first looks for
    /// alerts in front of it, which makes the gap longer.
    @MainActor private func doubleTap(
        _ key: String, _ modifiers: XCUIElement.KeyModifierFlags, in window: XCUIElement, of app: XCUIApplication
    ) {
        for _ in 0..<Self.doubleTapTries {
            app.typeKey(key, modifierFlags: modifiers)
            app.typeKey(key, modifierFlags: modifiers)
            if control(Self.lockedCaption, in: window).waitForExistence(timeout: 2) { return }
            // fixed-wait: the next try must not make a double tap with the last one
            RunLoop.current.run(until: Date.now.addingTimeInterval(1))
        }
        XCTFail("A double tap of the keys didn't keep the garland faded")
    }

    /// At most this share of a side's colorful points shows while it is faded.
    private static let fadedShare = 4
    /// Far fewer than the classic garland changes on the shortest side of a screen of 1920 by 1080 points.
    private static let fewestPointsOnASide = 100
    /// How long the slider is held before the picture. Much longer than `GarlandStore.fadePreview`.
    private static let holdSeconds: TimeInterval = 5
    /// How many double taps `doubleTap` tries before the test fails. GitHub's Macs can be too slow several times in a row.
    private static let doubleTapTries = 10

    private enum Side: CaseIterable, CustomStringConvertible {
        case top, bottom, left, right

        var description: String {
            switch self {
            case .top: "top"
            case .bottom: "bottom"
            case .left: "left side"
            case .right: "right side"
            }
        }
    }

    /// The edges of the screen and a picture of them without the garland, to tell the charms from the wallpaper.
    private struct GarlandScreen {
        let area: CGRect
        let dark: Screenshot
        /// Where something else than the garland changes its colors, such as the panel with charms of its own.
        let ignored: CGRect

        /// The strip a side's charms hang in, without the corners, which belong to two sides.
        func strip(_ side: Side) -> CGRect {
            // The corners are as deep as the top and bottom.
            let rowDepth = FadeTests.rowDepth
            let sideDepth = FadeTests.sideDepth
            let width = area.width - 2 * rowDepth
            let height = area.height - 2 * rowDepth
            return switch side {
            case .top: CGRect(x: area.minX + rowDepth, y: area.minY, width: width, height: rowDepth)
            case .bottom: CGRect(x: area.minX + rowDepth, y: area.maxY - rowDepth, width: width, height: rowDepth)
            case .left: CGRect(x: area.minX, y: area.minY + rowDepth, width: sideDepth, height: height)
            case .right: CGRect(x: area.maxX - sideDepth, y: area.minY + rowDepth, width: sideDepth, height: height)
            }
        }

        /// How many colorful points of the side the garland adds in `shot`, outside of `ignored`.
        func changes(_ shot: Screenshot, on side: Side) -> Int {
            shot.colorfulChanges(from: dark, in: strip(side)).count { !ignored.contains($0) }
        }
    }

    /// Turns the snow off and takes a picture without the garland, then turns the garland back on and waits for it.
    @MainActor private func garlandScreen(of app: XCUIApplication) throws -> GarlandScreen {
        let panel = openPanel(of: app)
        // Snowflakes over a colorful wallpaper would count as charms.
        panel.checkBoxes["Snow"].click()
        let lights = panel.checkBoxes["Lights"]
        lights.click()
        XCTAssertTrue(eventually { lights.value as? String == "Off" }, "The lights stayed on")
        // fixed-wait: only a picture shows that the last flakes and the charms are gone
        RunLoop.current.run(until: Date.now.addingTimeInterval(4))
        let dark = try screenshot("Without the garland")
        lights.click()
        XCTAssertTrue(eventually { lights.value as? String == "On" }, "The lights stayed off")
        let panelFrame = panel.frame
        closePanel(of: app)
        // The pointer on the panel is near the top, whose charms would fade.
        try movePointerToTheMiddle(of: app, wait: 2)
        let area = try XCTUnwrap(overlay(of: app), "No decorations on the screen").frame
        return GarlandScreen(area: area, dark: dark, ignored: panelFrame)
    }

    /// Moves the pointer to the middle of the screen, far from every side, and waits `seconds` for the sides it left.
    @MainActor private func movePointerToTheMiddle(of app: XCUIApplication, wait seconds: TimeInterval) throws {
        try XCTUnwrap(overlay(of: app), "No decorations on the screen")
            .coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).hover()
        // fixed-wait: only a picture shows the fade, and nothing says when it ends
        RunLoop.current.run(until: Date.now.addingTimeInterval(seconds))
    }

    /// Opens the Lights page and scrolls to the fade shortcut at its end.
    @MainActor private func openLightsPage(of app: XCUIApplication) -> XCUIElement {
        let window = openWindow(of: app)
        show("Lights", in: window)
        window.scrollViews.element(boundBy: 1).scroll(byDeltaX: 0, deltaY: -600)
        return window
    }
}
