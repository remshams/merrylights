import XCTest

/// The main window and its pages. The tests of MerryCore cover what the settings do. These check that each page
/// opens and has its controls, not what they do.
final class MainWindowTests: EndToEndTestCase {
    /// The controls of each page, by label. Add a control here when a page gets one, and take it out when it goes.
    static let pages: [(title: String, controls: [String])] = [
        (
            "Workshop",
            [
                "Hang the Classic '95 garland", "Hang the Midnight garland", "The top, 4 charms",
                "The bottom, 4 charms", "Standard bulbs",
            ]
        ),
        (
            "Lights",
            [
                "Sing along", "Always on", "Tempo", "Sing along with other apps", "Show the garland", "Size",
                "Hang the garland",
                "Step aside for the pointer", "Hold to fade the garland", "Opacity when faded", "1995 pixels",
            ]
        ),
        ("Snow", ["Let it snow", "Calm snow", "Amount", "Wind", "Snow settles", "Blizzard now"]),
        (
            "Music box",
            [
                "Previous song", "Play", "Next song", "Volume", "Instrument", "Shuffle", "Play during the night show",
                "Keep the Christmas songs after 26 December", "Add a MIDI file…",
            ]
        ),
        ("Surprises", ["How often", "Keep the Christmas surprises after 26 December", "Surprise me"]),
        ("Advent calendar", ["Door 1", "Door 24"]),
        ("Night show", ["Start the show", "Greeting", "Start by itself"]),
        ("Settings", ["Celebrate", "Follow dark mode", "Switch the lights", "Switch the snow"]),
    ]

    @MainActor func testTheWorkshopButtonOpensTheWorkshop() {
        let window = openWindow(of: launch())
        XCTAssertTrue(
            eventually { self.isShowing("Workshop", in: window) }, "The Workshop didn't open")
    }

    @MainActor func testEveryPageOpensWithItsControls() {
        let window = openWindow(of: launch())
        for page in Self.pages {
            show(page.title, in: window)
            for name in page.controls {
                XCTAssertTrue(
                    control(name, in: window).exists,
                    "\(page.title) has no \(name). If it went on purpose, take it out of `pages`.")
            }
        }
    }

    @MainActor func testTheAdventCalendarIsGoneAtNewYear() {
        let window = openWindow(of: launch(occasion: .newYear))
        XCTAssertTrue(window.outlines.staticTexts["Night show"].exists, "The sidebar has no pages")
        XCTAssertFalse(window.outlines.staticTexts["Advent calendar"].exists, "The calendar is still there")
    }

    /// The Christmas surprises don't turn up by themselves at New Year, but the user can still ask for one.
    @MainActor func testAGreyedOutSurpriseCanStillBeClicked() {
        let window = openWindow(of: launch(occasion: .newYear))
        show("Surprises", in: window)
        let card = control("Santa's test flight", in: window)
        XCTAssertTrue(card.isEnabled, "The card is disabled")
        card.click()
        XCTAssertTrue(eventually { card.isSelected }, "The surprise didn't play")
    }

    /// Clicking a charm in the list hangs it on the box that is selected. A drag that XCUITest makes never starts a
    /// drag and drop session, so `WorkshopTests` check what a drop does instead.
    @MainActor func testClickingACharmHangsItOnTheSelectedBox() {
        let window = openWindow(of: launch())
        let box = control("The bottom, 4 charms", in: window)
        XCTAssertTrue(box.waitForExistence(timeout: Self.patience), "No box for the bottom with the classic garland")
        box.click()
        window.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Gold stars")).firstMatch.click()
        XCTAssertTrue(
            control("The bottom, 5 charms", in: window).waitForExistence(timeout: Self.patience),
            "The charm didn't hang on the bottom")
    }
}
