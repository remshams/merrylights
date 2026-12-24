import AppKit
import Carbon.HIToolbox

/// Notices that the user wants a surprise out of the way: they press Escape or click on it.
///
/// Escape is a hot key, so the app in front doesn't get it. That's why this listens only while a surprise shows. A click
/// still goes to the window behind the surprise. macOS only reports it, which needs no privacy permission for clicks.
final class SurpriseStopper {
    /// Set it to true while a surprise plays that the user can see.
    var isListening = false {
        didSet { if isListening != oldValue { isListening ? listen() : rest() } }
    }

    private let isOnSurprise: () -> Bool
    private let stop: () -> Void
    private lazy var escape: HotKey = HotKey(.stopSurprise) { [weak self] _ in self?.stopSurprise() }
    private var monitors: [Any] = []

    /// `isOnSurprise` says whether the pointer is on the surprise.
    init(isOnSurprise: @escaping () -> Bool, stop: @escaping () -> Void) {
        self.isOnSurprise = isOnSurprise
        self.stop = stop
    }

    isolated deinit { monitors.forEach(NSEvent.removeMonitor) }

    private func listen() {
        // When another app took Escape first, a click still works.
        _ = escape.register(keyCode: kVK_Escape)
        // One sees the clicks in other apps, the other those in our own windows.
        monitors = [
            NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] _ in self?.noticeClick() },
            NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
                self?.noticeClick()
                return event
            },
        ].compactMap(\.self)
    }

    private func rest() {
        escape.unregister()
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
    }

    private func noticeClick() {
        if isOnSurprise() { stopSurprise() }
    }

    /// Escape belongs to the app in front again at once, not only after the next look at the store.
    private func stopSurprise() {
        stop()
        isListening = false
    }
}
