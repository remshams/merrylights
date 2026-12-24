import AppKit
import Carbon.HIToolbox
import MerryCore
import Observation

/// Listens for the fade shortcut in any app, and tells `GarlandStore` when the user releases it.
final class FadeHotKey {
    private weak var garland: GarlandStore?
    private var hotKey: HotKey?
    /// What `hotKey` listens for. Nil while the user records new keys, so the old ones reach the recorder.
    private var registered: Shortcut?

    /// Listens for the store's shortcut from now on, and again each time the user records another one. `onPress` gets the
    /// time on the clock of `GarlandStore.pressFadeShortcut`.
    func start(_ garland: GarlandStore, onPress: @escaping (Double) -> Void) {
        self.garland = garland
        hotKey = HotKey(.fade, onPress: onPress) { [weak garland] in garland?.releaseFadeShortcut(at: $0) }
        Task { [weak self] in
            // This fires for every change of the garland's settings, so it registers only when the keys change.
            let shortcuts = Observations { garland.isRecordingFadeShortcut ? nil : garland.fadeShortcut }
            for await shortcut in shortcuts {
                guard let self else { return }
                if shortcut != registered { register(shortcut) }
            }
        }
    }

    /// Ends a hold once the shortcut's modifier keys are up. Carbon can miss the release, for example when the screen
    /// locks while the keys are down, and a frame can see the keys up before the release arrives. The release that
    /// comes later changes nothing. Call it before reading the switch. It writes only when a hold ends, so the views
    /// that show the switch don't redraw every frame.
    func noticeModifiers() {
        guard let garland, garland.fadeSwitch.isHeld, let registered,
            !Shortcut.Modifiers(NSEvent.modifierFlags).isSuperset(of: registered.modifiers)
        else { return }
        // The same clock as the time of Carbon's events.
        garland.releaseFadeShortcut(at: GetCurrentEventTime())
    }

    private func register(_ shortcut: Shortcut?) {
        registered = shortcut
        guard let shortcut else {
            hotKey?.unregister()
            garland?.isFadeShortcutTaken = false
            return
        }
        let isFree = hotKey?.register(
            keyCode: shortcut.keyCode, modifiers: Self.carbonModifiers(shortcut.modifiers))
        garland?.isFadeShortcutTaken = isFree == false
    }

    private static func carbonModifiers(_ modifiers: Shortcut.Modifiers) -> Int {
        let bits: [(Shortcut.Modifiers, Int)] = [
            (.control, controlKey), (.option, optionKey), (.shift, shiftKey), (.command, cmdKey),
        ]
        return bits.reduce(0) { modifiers.contains($1.0) ? $0 | $1.1 : $0 }
    }
}
