import AppKit
import MerryCore
import SwiftUI
import Testing

@testable import Merrylights

/// The page in a real window off the screen, because a view without a window has no visible part.
struct MusicBoxPageTests {
    private static let size = CGSize(width: 766, height: 722)
    private static let songCount = 300

    /// Shows a form until it stands still, which takes longer on a busy Mac, and measures the page it scrolls.
    private func measure(_ view: some View) async throws -> (height: CGFloat, buttons: Int) {
        let window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -4000, y: 0), size: Self.size), styleMask: [.titled],
            backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: view)
        window.orderFrontRegardless()
        defer { window.close() }
        var last: (height: CGFloat, buttons: Int) = (0, 0)
        for _ in 0..<50 {
            try await Task.sleep(for: .seconds(0.2))
            let page = all(NSScrollView.self, in: window.contentView).first?.documentView
            let now = (height: page?.frame.height ?? 0, buttons: all(NSButton.self, in: page).count)
            if now.height > 0, now == last { return now }
            last = now
        }
        Issue.record("The form didn't show up or never stood still")
        return last
    }

    /// Every view below `view`, of one kind.
    private func all<Kind: NSView>(_ kind: Kind.Type, in view: NSView?) -> [Kind] {
        guard let view else { return [] }
        return (view as? Kind).map { [$0] } ?? view.subviews.flatMap { all(kind, in: $0) }
    }

    private func buttons(tabReachesButtons: Bool) async throws -> Int {
        let runtime = Snapshots.makeRuntime(songs: ManySongs(count: Self.songCount))
        return try await measure(MusicBoxPage(tabReachesButtons: tabReachesButtons).holiday(runtime)).buttons
    }

    /// Each song has a checkbox, so a page that builds every row has more buttons than songs.
    @Test func aLongListBuildsOnlyTheRowsNearTheVisiblePart() async throws {
        let count = try await buttons(tabReachesButtons: false)
        #expect(count > 0, "The page has no buttons to count")
        #expect(count < Self.songCount)
    }

    /// Tab stops at the last row that is built.
    @Test func theKeyboardGetsEveryRow() async throws {
        #expect(try await buttons(tabReachesButtons: true) > Self.songCount)
    }

    /// `LazyFormRows` copies the distances of macOS's own form rows. This notices when macOS changes them. Most of the
    /// rows are far below the visible part, so it also notices when SwiftUI guesses their height wrong.
    @Test func lazyRowsAreAsHighAsTheRowsOfAForm() async throws {
        let items = (1...200).map { Item(id: $0) }
        func height(buildsAll: Bool) async throws -> CGFloat {
            let form = Form { LazyFormRows(items: items, buildsAll: buildsAll) { Text("\($0.id)") } }
            return try await measure(form.formStyle(.grouped)).height
        }
        #expect(try await height(buildsAll: false) == height(buildsAll: true))
    }

    private struct Item: Identifiable, Equatable { let id: Int }
}

private final class ManySongs: SongFiles {
    let count: Int

    init(count: Int) { self.count = count }

    func names() -> [String] { (1...count).map { "Song \($0).mid" } }
    func data(named name: String) throws -> Data { Data() }
    func add(_ source: URL) throws -> String { source.lastPathComponent }
    func remove(_ name: String) {}
}
