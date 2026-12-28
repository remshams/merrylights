import AppKit
import XCTest

/// The user gets a surprise out of the way with Escape or a click. `SurpriseStoreTests` and `StoppedSurpriseTests` check
/// how it goes. These check that the key and the click reach the running app, and what the app behind it gets.
final class StopSurpriseTests: EndToEndTestCase {
    /// The first Escape stops the surprise and goes nowhere else. The next one belongs to the app in front again. The
    /// recorder of the fade shortcut shows both, because Escape cancels it.
    @MainActor func testOnlyTheFirstEscapeIsTaken() throws {
        let app = launch()
        let window = openWindow(of: app)
        play(Self.northernLights, in: window)
        let start = Date.now
        show("Lights", in: window)
        window.scrollViews.element(boundBy: 1).scroll(byDeltaX: 0, deltaY: -600)
        window.buttons["⌃⌥⌘G"].click()
        let recording = window.buttons["Press the keys…"]
        XCTAssertTrue(recording.waitForExistence(timeout: Self.patience), "Recording didn't start")

        app.typeKey(.escape, modifierFlags: [])
        // fixed-wait: nothing on this page shows that the app has handled the first Escape
        RunLoop.current.run(until: Date.now.addingTimeInterval(1))
        XCTAssertTrue(recording.exists, "The Escape that stops a surprise also canceled the recording")
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(
            window.buttons["⌃⌥⌘G"].waitForExistence(timeout: Self.patience), "The next Escape didn't reach the window")

        show("Surprises", in: window)
        XCTAssertFalse(card(Self.northernLights, in: window).isSelected, "The surprise still plays")
        XCTAssertLessThan(Date.now.timeIntervalSince(start), Self.lightsEnd, "The surprise may have ended by itself")
    }

    /// Escape works while another app is in front.
    @MainActor func testEscapeInAnotherAppStopsASurprise() throws {
        let app = launch()
        let window = openWindow(of: app)
        let card = play(Self.northernLights, in: window)
        let start = Date.now
        activateFinder()
        XCUIApplication(bundleIdentifier: Self.finder).typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(eventually { !card.isSelected }, "Escape didn't stop the surprise")
        XCTAssertLessThan(Date.now.timeIntervalSince(start), Self.lightsEnd, "The surprise may have ended by itself")
    }

    /// A click on the candle arch stops it, and what is behind the arch gets the click too.
    @MainActor func testAClickOnASurpriseStopsItAndReachesTheWindowBehind() throws {
        let app = launch()
        let window = openWindow(of: app)
        let screen = try XCTUnwrap(overlay(of: app), "No decorations on the screen").frame
        window.buttons["_XCUI:ZoomWindow"].click()
        XCTAssertTrue(eventually { window.frame.minX <= screen.minX + 1 }, "The window didn't fill the screen")

        // The middle of the arch, over an empty part of the page.
        let arch = CGRect(x: screen.midX - 150, y: screen.maxY - 220, width: 300, height: 160)
        var start = playArch(in: window)
        show("Settings", in: window)
        // fixed-wait: the arch stands only after some seconds of its show
        RunLoop.current.run(until: start.addingTimeInterval(Self.archStands))
        click(CGPoint(x: arch.midX, y: arch.midY), in: window)
        show("Surprises", in: window)
        let archCard = card(Self.arch, in: window)
        XCTAssertTrue(eventually { !archCard.isSelected }, "The click didn't stop the surprise")
        XCTAssertLessThan(Date.now.timeIntervalSince(start), Self.archEnds, "The arch may have ended by itself")

        start = playArch(in: window)
        // Its own card is behind the arch too on some screens. It is selected already, so it can't show the click.
        let behind = window.buttons.allElementsBoundByIndex.lazy
            .map { (card: $0, seen: $0.frame.intersection(arch)) }
            .first { $0.seen.width > 40 && $0.seen.height > 20 && !$0.card.isSelected }
        let (card, seen) = try XCTUnwrap(behind, "No other card behind the arch")
        // fixed-wait: the arch stands only after some seconds of its show
        RunLoop.current.run(until: start.addingTimeInterval(Self.archStands))
        click(CGPoint(x: seen.midX, y: seen.midY), in: window)
        XCTAssertLessThan(Date.now.timeIntervalSince(start), Self.archEnds, "The arch may have ended before the click")
        XCTAssertTrue(eventually { card.isSelected }, "The click on the arch didn't reach the card behind it")
    }

    /// A long surprise, which leaves enough time for the way to the recorder. It is only light in the sky, so no
    /// click on the way can stop it. `Surprise.duration` says how long it plays. The tests can't import it, so this stays
    /// a second below.
    private static let northernLights = "Northern lights"
    private static let lightsEnd: TimeInterval = 21
    private static let arch = "Schwibbogen"
    /// Seconds after which the arch stands, and a second less than its `Surprise.duration`.
    private static let archStands: TimeInterval = 5
    private static let archEnds: TimeInterval = 14

    @MainActor private func playArch(in window: XCUIElement) -> Date {
        play(Self.arch, in: window)
        return .now
    }

    /// Asks for a surprise on its page, which shows the card as selected while it plays.
    @discardableResult
    @MainActor private func play(_ surprise: String, in window: XCUIElement) -> XCUIElement {
        show("Surprises", in: window)
        let card = card(surprise, in: window)
        card.click()
        XCTAssertTrue(eventually { card.isSelected }, "\(surprise) didn't play")
        return card
    }

    /// The card of a surprise on the page that shows. Scrolls down until all of it is above the Dock, because the page
    /// builds only the cards near its visible part.
    @MainActor private func card(_ surprise: String, in window: XCUIElement) -> XCUIElement {
        let page = window.scrollViews.element(boundBy: 1)
        let card = control(surprise, in: window)
        let dockTop = NSScreen.screens.first.map { $0.frame.maxY - $0.visibleFrame.minY } ?? .infinity
        let bottom = min(page.frame.maxY, dockTop)
        // More than enough steps for the whole page, each shorter than what shows of it.
        for _ in 0..<10 {
            if card.exists, card.frame.maxY <= bottom { return card }
            page.scroll(byDeltaX: 0, deltaY: -300)
        }
        XCTFail("No card for \(surprise) in reach")
        return card
    }
}
