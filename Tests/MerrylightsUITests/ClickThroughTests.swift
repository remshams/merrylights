import AppKit
import XCTest

/// The decorations never take a click. It goes to whatever is behind them.
final class ClickThroughTests: EndToEndTestCase {
    /// Zooms the main window to fill the screen, so the left wire hangs over its sidebar, and clicks a charm that covers
    /// a page's row. The charms on the sides don't swing, so the charm is still there when the click comes. The page
    /// opens only when the click reaches the sidebar.
    @MainActor func testAClickOnACharmGoesToTheWindowBehindIt() throws {
        let app = launch()
        let window = openWindow(of: app)
        show("Lights", in: window)
        // A charm near the pointer turns see-through, which would let the click through anyway.
        // The switch sits below the visible part of the page.
        window.scrollViews.element(boundBy: 1).scroll(byDeltaX: 0, deltaY: -600)
        let stepsAside = try XCTUnwrap(formSwitch("Step aside for the pointer", in: window), "No switch to step aside")
        if isOn(stepsAside) { stepsAside.click() }
        XCTAssertTrue(eventually { !self.isOn(stepsAside) }, "The charms still step aside")

        let screen = try XCTUnwrap(overlay(of: app), "No decorations on the screen").frame
        // A drag that XCUITest makes doesn't move a window, so the zoom button does.
        window.buttons["_XCUI:ZoomWindow"].click()
        XCTAssertTrue(eventually { window.frame.minX <= screen.minX + 1 }, "The window didn't fill the screen")

        // The charms over the sidebar are what the Show the garland switch takes away.
        let showsGarland = try XCTUnwrap(formSwitch("Show the garland", in: window), "No switch for the garland")
        XCTAssertTrue(isOn(showsGarland), "The garland is off")
        // fixed-wait: only a picture shows that the zoom has ended and the charms are lit
        RunLoop.current.run(until: Date.now.addingTimeInterval(1))
        let lit = try screenshot("Garland over the sidebar")
        showsGarland.click()
        XCTAssertTrue(eventually { !self.isOn(showsGarland) }, "The garland didn't go")
        // fixed-wait: only a picture shows that the garland is gone
        RunLoop.current.run(until: Date.now.addingTimeInterval(1))
        let dark = try screenshot("Sidebar without the garland")
        showsGarland.click()
        // Without the garland, the click below would reach the sidebar anyway and prove nothing.
        XCTAssertTrue(eventually { self.isOn(showsGarland) }, "The garland didn't come back")
        // fixed-wait: only a picture shows that the garland is back
        RunLoop.current.run(until: Date.now.addingTimeInterval(1))

        // A click on the row of the page that shows already would change nothing.
        let rows = MainWindowTests.pages.map(\.title).filter { $0 != "Lights" }.map { page in
            (page, window.outlines.staticTexts[page].firstMatch.frame)
        }
        let wire = CGRect(x: screen.minX, y: window.frame.minY, width: 60, height: window.frame.height)
        func row(at point: CGPoint) -> String? { rows.first { abs($0.1.midY - point.y) < 8 }?.0 }
        let charm = try XCTUnwrap(
            middleOfLargestCharm(lit.colorfulChanges(from: dark, in: wire).filter { row(at: $0) != nil }),
            "No charm over a page's row")
        let page = try XCTUnwrap(row(at: charm))

        click(charm, in: window)
        XCTAssertTrue(
            eventually { self.isShowing(page, in: window) },
            "The click on the charm didn't reach the \(page) row behind it")
    }

    /// The point with the most colorful neighbors, which lies well inside a charm.
    private func middleOfLargestCharm(_ points: [CGPoint]) -> CGPoint? {
        let found = Set(points.map { [Int($0.x), Int($0.y)] })
        return points.max { neighbors($0, in: found) < neighbors($1, in: found) }
    }

    private func neighbors(_ point: CGPoint, in found: Set<[Int]>) -> Int {
        var count = 0
        for dx in stride(from: -8, through: 8, by: 2) {
            for dy in stride(from: -8, through: 8, by: 2) where found.contains([Int(point.x) + dx, Int(point.y) + dy]) {
                count += 1
            }
        }
        return count
    }
}
