import AppKit
import Synchronization
import XCTest

/// Launches the app with settings and files of its own, and reads what it shows.
///
/// `scripts/e2e-tests.py` quits the installed Merrylights first, because its decorations would get in the way of the
/// clicks and pictures, and deletes the tested build's settings and files afterwards.
class EndToEndTestCase: XCTestCase {
    /// How long the app gets for anything to show up.
    static let patience: TimeInterval = 10

    /// How far the garland reaches into the screen in points, from the top and bottom, where the charms hang from the
    /// wire, and from the left and right. They hold the charms at the default size of `GarlandStore`, which the tests
    /// can't import.
    static let rowDepth: CGFloat = 90
    static let sideDepth: CGFloat = 70

    override func setUp() {
        continueAfterFailure = false
    }

    /// What the app celebrates, as `OccasionChoice` saves it. The tests can't import it.
    enum Occasion: String { case christmas, newYear }

    /// Launches the app. A new name starts with the settings a new user has. `isFirstLaunch` leaves out that it ran
    /// before, so it shows its window. `occasion` goes before the saved setting, so the tests see the same on every
    /// day of the year.
    @MainActor func launch(
        _ name: String = UUID().uuidString, isFirstLaunch: Bool = false, occasion: Occasion = .christmas
    ) -> XCUIApplication {
        let app = XCUIApplication()
        // UserDefaults reads the hexadecimal digits between angle brackets as data, which is how the app saves settings.
        let setting = Data("\"\(occasion.rawValue)\"".utf8).map { String(format: "%02x", $0) }.joined()
        app.launchArguments =
            ["--isolated", name, "-occasion", "<\(setting)>"] + (isFirstLaunch ? [] : ["-hasLaunched", "YES"])
        app.launch()
        XCTAssertTrue(app.statusItems.firstMatch.waitForExistence(timeout: Self.patience), "No status item")
        return app
    }

    /// The see-through window that covers the screen, apart from the menu bar and the Dock.
    @MainActor func overlay(of app: XCUIApplication) -> XCUIElement? {
        dialog(of: app) { $0 > Self.widestPanel }
    }

    /// Opens the panel behind the menu bar icon.
    ///
    /// macOS closes a menu bar panel when the mouse button comes up more than half a second after it went down, and a
    /// busy Mac can deliver the release of a quick click that late. When the panel is gone after a click longer than
    /// `longClick`, this clicks again. A panel that closes after a shorter click is the app's fault and fails the test.
    @MainActor func openPanel(of app: XCUIApplication) -> XCUIElement {
        let icon = app.statusItems.firstMatch
        let held = secondsHeld { icon.click() }
        if held > Self.longClick, !hasPanel(app) {
            XCTContext.runActivity(named: "Click again, because macOS saw the button down for \(held) seconds") { _ in
                icon.click()
            }
        }
        let panel = dialog(of: app) { $0 <= Self.widestPanel }
        XCTAssertNotNil(panel, "The panel didn't open. The first click held the button for \(held) seconds")
        return panel ?? app.dialogs.firstMatch
    }

    /// Closes the panel that `openPanel` opened. The element it returned can't tell, because XCUITest finds a dialog
    /// by its place among the app's dialogs, and the overlay takes that place.
    @MainActor func closePanel(of app: XCUIApplication) {
        app.statusItems.firstMatch.click()
        XCTAssertTrue(eventually { !self.hasPanel(app) }, "The panel stayed open")
    }

    @MainActor func hasPanel(_ app: XCUIApplication) -> Bool {
        app.dialogs.allElementsBoundByIndex.contains { $0.frame.width <= Self.widestPanel }
    }

    /// Less than the half second macOS allows, because `secondsHeld` can come out a tenth of a second short on GitHub's
    /// Macs. Clicks they deliver on time stay below it.
    private static let longClick: TimeInterval = 0.3

    /// How long macOS saw the mouse button down during `click`. Looks from another thread, because `click` blocks this
    /// one.
    @MainActor private func secondsHeld(during click: () -> Void) -> TimeInterval {
        let held = Mutex<TimeInterval>(0)
        let end = Date.now.addingTimeInterval(Self.patience)
        DispatchQueue.global(qos: .userInteractive).async {
            var pressed: Date?
            while Date.now < end {
                let isDown = CGEventSource.buttonState(.combinedSessionState, button: .left)
                if isDown, pressed == nil { pressed = .now }
                if let pressed {
                    held.withLock { $0 = Date.now.timeIntervalSince(pressed) }
                    if !isDown { return }
                }
                // fixed-wait: the pause between two looks
                Thread.sleep(forTimeInterval: 0.005)
            }
        }
        click()
        return held.withLock { $0 }
    }

    /// Wider than the panel and narrower than any screen.
    private static let widestPanel: CGFloat = 600

    /// The first of the app's dialogs whose width fits, once one shows up.
    @MainActor private func dialog(of app: XCUIApplication, width fits: (CGFloat) -> Bool) -> XCUIElement? {
        var found: XCUIElement?
        _ = eventually {
            found = app.dialogs.allElementsBoundByIndex.first { fits($0.frame.width) }
            return found != nil
        }
        return found
    }

    /// Opens the main window through the panel.
    @MainActor func openWindow(of app: XCUIApplication) -> XCUIElement {
        openPanel(of: app).buttons["Workshop…"].click()
        let window = app.windows["Merrylights"]
        XCTAssertTrue(window.waitForExistence(timeout: Self.patience), "The window didn't open")
        return window
    }

    /// Shows a page of the main window.
    @MainActor func show(_ page: String, in window: XCUIElement) {
        window.outlines.staticTexts[page].click()
        XCTAssertTrue(eventually { self.isShowing(page, in: window) }, "\(page) didn't open")
    }

    /// Clicks a point of the screen, whatever covers `window` there.
    @MainActor func click(_ point: CGPoint, in window: XCUIElement) {
        window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: point.x - window.frame.minX, dy: point.y - window.frame.minY)).click()
    }

    /// True while the page's row in the sidebar is selected.
    @MainActor func isShowing(_ page: String, in window: XCUIElement) -> Bool {
        window.outlines.cells.containing(.staticText, identifier: page).firstMatch.isSelected
    }

    /// The element whose label, title or text is `name`, whatever kind it is. A switch in a form has its name in a text
    /// beside it. A button's label can go on with a comma and its description, so "Play" is not "Play during the night
    /// show" and "Door 1" is not "Door 18".
    @MainActor func control(_ name: String, in element: XCUIElement) -> XCUIElement {
        element.descendants(matching: .any).matching(
            NSPredicate(
                format: "label == %@ OR title == %@ OR value == %@ OR label BEGINSWITH %@", name, name, name,
                "\(name), ")
        ).firstMatch
    }

    /// The switch in the row of a form whose name is `name`.
    @MainActor func formSwitch(_ name: String, in window: XCUIElement) -> XCUIElement? {
        let row = control(name, in: window).frame
        return window.switches.allElementsBoundByIndex.first { abs($0.frame.minY - row.minY) < 4 }
    }

    /// True for a switch or checkbox that is on.
    @MainActor func isOn(_ element: XCUIElement) -> Bool {
        switch element.value {
        case let number as NSNumber: number.boolValue
        case let text as String: text == "1" || text == "On"
        default: false
        }
    }

    /// Waits until `condition` holds, for up to `patience` seconds.
    func eventually(_ condition: () -> Bool) -> Bool {
        let end = Date.now.addingTimeInterval(Self.patience)
        while Date.now < end {
            if condition() { return true }
            // fixed-wait: the pause between two looks
            RunLoop.current.run(until: Date.now.addingTimeInterval(0.2))
        }
        return condition()
    }

    var frontmostApp: String? { NSWorkspace.shared.frontmostApplication?.bundleIdentifier }

    /// Makes Finder the active app.
    @MainActor func activateFinder() {
        XCUIApplication(bundleIdentifier: Self.finder).activate()
        XCTAssertTrue(eventually { self.frontmostApp == Self.finder }, "Finder didn't become active")
    }

    static let finder = "com.apple.finder"

    /// A picture of the screen, kept with the test's results.
    @MainActor func screenshot(_ name: String) throws -> Screenshot {
        try keep(XCUIScreen.main.screenshot(), as: name)
    }

    /// Keeps a picture with the test's results and returns its pixels.
    @MainActor func keep(_ shot: XCUIScreenshot, as name: String) throws -> Screenshot {
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        return try Screenshot(
            try XCTUnwrap(shot.image.cgImage(forProposedRect: nil, context: nil, hints: nil), "No pixels in \(name)"))
    }
}

/// The pixels of a picture of the screen, addressed in points from the top left as the accessibility frames are.
struct Screenshot {
    private let pixels: [UInt8]
    private let width: Int
    private let height: Int
    private let scale: Double

    init(_ image: CGImage) throws {
        width = image.width
        height = image.height
        scale = Double(width) / Double(NSScreen.screens.first?.frame.width ?? CGFloat(width))
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        try pixels.withUnsafeMutableBytes { buffer in
            let context = try XCTUnwrap(
                CGContext(
                    data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                    bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                "No room for the pixels")
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }
        self.pixels = pixels
    }

    /// Red, green and blue from 0 to 1.
    private func color(at point: CGPoint) -> (red: Double, green: Double, blue: Double) {
        let x = min(max(Int(point.x * scale), 0), width - 1)
        let y = min(max(Int(point.y * scale), 0), height - 1)
        let index = (y * width + x) * 4
        return (Double(pixels[index]) / 255, Double(pixels[index + 1]) / 255, Double(pixels[index + 2]) / 255)
    }

    /// The points in `area` where this picture shows something colorful that `other` doesn't. Snow is white, so it
    /// doesn't count. Checks every other point, which is enough for a charm.
    func colorfulChanges(from other: Screenshot, in area: CGRect) -> [CGPoint] {
        var found: [CGPoint] = []
        for y in stride(from: area.minY, to: area.maxY, by: 2) {
            for x in stride(from: area.minX, to: area.maxX, by: 2) {
                let point = CGPoint(x: x, y: y)
                let here = color(at: point)
                let there = other.color(at: point)
                let saturation = max(here.red, here.green, here.blue) - min(here.red, here.green, here.blue)
                let change = abs(here.red - there.red) + abs(here.green - there.green) + abs(here.blue - there.blue)
                if saturation > 0.35, change > 0.5 { found.append(point) }
            }
        }
        return found
    }
}
