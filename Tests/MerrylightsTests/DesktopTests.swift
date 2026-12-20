import CoreGraphics
import Testing

@testable import Merrylights

struct DesktopTests {
    /// The visible part of a screen below a menu bar of 30 points, in AppKit's coordinates.
    private let area = CGRect(x: 0, y: 0, width: 1920, height: 1050)

    /// AppKit counts from the bottom, the overlay from the top. A point that comes out upside down puts the charms that
    /// step aside at the wrong edge.
    @Test func aPointCountsFromTheTopLeftOfTheArea() {
        #expect(Desktop.point(CGPoint(x: 100, y: 1000), in: area) == CGPoint(x: 100, y: 50))
        #expect(Desktop.point(CGPoint(x: 100, y: 0), in: area) == CGPoint(x: 100, y: 1050))
    }

    @Test func aPointOnASecondScreenCountsFromThatScreen() {
        let second = CGRect(x: 1920, y: 200, width: 1280, height: 800)
        #expect(Desktop.point(CGPoint(x: 2000, y: 900), in: second) == CGPoint(x: 80, y: 100))
    }

    /// The pointer can rest on the top or right edge, which a rectangle leaves out. It still counts.
    @Test func aPointOnTheEdgeCounts() {
        #expect(Desktop.point(CGPoint(x: 100, y: 1050), in: area) == CGPoint(x: 100, y: 0))
        #expect(Desktop.point(CGPoint(x: 1920, y: 500), in: area) == CGPoint(x: 1920, y: 550))
        #expect(Desktop.point(CGPoint(x: 100, y: 1052), in: area) == nil)
    }

    @Test func aPointOutsideTheAreaIsNone() {
        #expect(Desktop.point(CGPoint(x: 100, y: 1100), in: area) == nil)
        #expect(Desktop.point(CGPoint(x: -50, y: 500), in: area) == nil)
    }

    /// The snow also needs the pointer over the Dock, below the overlay.
    @Test func aPointerOverTheDockCountsFromTheOverlay() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let area = CGRect(x: 0, y: 80, width: 1920, height: 970)
        #expect(Desktop.point(CGPoint(x: 100, y: 30), in: area) == nil)
        #expect(Desktop.point(CGPoint(x: 100, y: 30), in: area, on: screen) == CGPoint(x: 100, y: 1020))
        #expect(Desktop.point(CGPoint(x: 100, y: -30), in: area, on: screen) == nil)
    }
}
