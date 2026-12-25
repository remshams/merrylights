import AppKit
import MerryCore
import SwiftUI
import Testing

@testable import Merrylights

struct MainWindowViewTests {
    @Test func onlyTheAdventCalendarGoesAtNewYear() {
        #expect(MainPage.pages(during: .christmas) == MainPage.allCases)
        #expect(MainPage.pages(during: .newYear) == MainPage.allCases.filter { $0 != .advent })
    }

    /// The real window, off the screen, because the split view changes the selection too when a page's row goes.
    @Test func anOpenCalendarGivesWayToTheWorkshopWhenNewYearBegins() async throws {
        let runtime = Snapshots.makeRuntime()
        runtime.mainWindow.page = .advent
        let window = NSWindow(
            contentRect: CGRect(x: -4000, y: 0, width: 980, height: 760), styleMask: [.titled], backing: .buffered,
            defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: MainWindowView().holiday(runtime))
        window.orderFrontRegardless()
        defer { window.close() }
        // The sidebar has selected the calendar's row.
        #expect(try await eventually { (sidebar(in: window.contentView)?.selectedRow ?? -1) >= 0 })
        #expect(runtime.mainWindow.page == .advent)
        runtime.occasions.choice = .newYear
        #expect(try await eventually { runtime.mainWindow.page != .advent })
        #expect(runtime.mainWindow.page == .workshop)
    }

    private func sidebar(in view: NSView?) -> NSTableView? {
        view as? NSTableView ?? view?.subviews.lazy.compactMap { sidebar(in: $0) }.first
    }
}
